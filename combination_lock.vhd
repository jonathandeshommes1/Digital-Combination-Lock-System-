-- Captures 4-bit switch input on each user button press
-- Stores the entered digits and evaluates correctness
-- Controls LED outputs and 7-segment displays for feedback
-- Manages pass, fail, and timed lockout states

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;


entity combination_lock is   
    
    generic (
        chck_time_s : integer := 3;
        lock_time_s : integer := 10;
        clk_freq_HZ : integer := 50000000;
        code0       : std_logic_vector(3 downto 0) := "0001"; --1
        code1       : std_logic_vector(3 downto 0) := "0010"; --2
        code2       : std_logic_vector(3 downto 0) := "0110"; --6
        code3       : std_logic_vector(3 downto 0) := "1001"  --9        
    );
    port (
        clk  : in std_logic;
        rst  : in std_logic;
        btn  : in std_logic;                                            --push_button
        sw   : in std_logic_vector(3 downto 0);                         --switches
        ledr : out std_logic_vector(9 downto 0);                        --leds
        seg0, seg1, seg2,seg3 : out std_logic_vector(6 downto 0)        --7-segment-display 
    );
end entity;
architecture Behavior of combination_lock is 
    --FSM state declaration
    type state is (S_CAPTURE_0, S_CAPTURE_1, S_CAPTURE_2, S_CAPTURE_3, S_CHECK, S_PASS, S_FAIL, S_LOCK);
    signal pr_state, nx_state : state := S_CAPTURE_0;  
    
    --store user entries
    type e_array is array (0 to 3) of std_logic_vector(3 downto 0); 
    signal entry : e_array := (others => (others => '1'));
    
    --counter
    signal counter_limit : integer := 0; 
 
    --led driver input
    signal crtl_in : integer range 0 to 3;
    
    --synchronous button state
    signal sync_btn : std_logic; 
    
    --debounced button state (detect pulse)
    signal btn_db   : std_logic;
    
    --btn_prv holds what btn_db held a cylce ago if btn_db changes (different for 1 cycle -> until btn_db_pr updates)
    signal btn_db_pr : std_logic;            
    signal btn_pulse : std_logic;  
        
    --seven segment display driver signals
    signal seg_in0, seg_in1, seg_in2, seg_in3 : integer range 0 to 15 := 15; --off
    
    signal sw_int : integer range 0 to 15 := 15;
       
begin
    sw_int <= to_integer(unsigned(sw));
    --synchronizer instantiation
    synch_inst : entity work.two_stage_synchronizer
        port map (clk => clk, rst => rst, async_in => btn, sync_out => sync_btn);
    
    --debouncer instantiation
    debnc_inst : entity work.debouncer 
        port map (clk => clk, rst => rst, btn_in => sync_btn, btn_db => btn_db);
        
    --seven segment display driver instantiation
    seg0_inst : entity work.seven_seg_driver port map (seg_in => seg_in0, seg_out => seg0);
    seg1_inst : entity work.seven_seg_driver port map (seg_in => seg_in1, seg_out => seg1);
    seg2_inst : entity work.seven_seg_driver port map (seg_in => seg_in2, seg_out => seg2);
    seg3_inst : entity work.seven_seg_driver port map (seg_in => seg_in3, seg_out => seg3);
   
   
    ------------------------------------------------
    --sequential section: (state transition)
    ------------------------------------------------  
    process (clk, rst)
        variable counter  : integer := 0;
        variable fail_count : integer range 0 to 3 := 0;

    begin
        if rst = '0' then
            counter := 0;
            pr_state <= S_CAPTURE_0;
            entry <= (others => (others => '1'));               
        elsif rising_edge(clk) then
            --pulse generation
            btn_db_pr <= btn_db;       
            
            case pr_state is
                -- 🔑 CAPTURE STATES (button-controlled)
                when S_CAPTURE_0 | S_CAPTURE_1 | S_CAPTURE_2 | S_CAPTURE_3 | S_CHECK =>
                    if (btn_pulse = '1') then
                        case pr_state is
                            when S_CAPTURE_0 => entry(0) <= sw; 
                            when S_CAPTURE_1 => entry(1) <= sw;  
                            when S_CAPTURE_2 => entry(2) <= sw; 
                            when S_CAPTURE_3 => entry(3) <= sw; 
                            when others      => null;
                        end case;
					    pr_state <= nx_state;
                    end if;
               when S_FAIL =>
                    if (fail_count = 3) then
                        fail_count  := 0;
                        pr_state <= S_LOCK; 
                    else                        
                        pr_state <= S_CAPTURE_0;
                        fail_count := fail_count + 1;            
                    end if;
                    entry <= (others => (others => '1')); 
                -- 🔒 LOCKOUT STATE (time-controlled)
                when others =>
                     if (counter < counter_limit) then
                        counter := counter + 1;
                     else
                        counter := 0;
                        entry <= (others => (others => '1')); 
                        pr_state <= nx_state;
                     end if;
                     entry <= (others => (others => '1'));                                          
            end case;             
        end if;
    end process;
    
    --detect falling edge
    btn_pulse <= (not btn_db) and btn_db_pr; 
       
    ------------------------------------------------------
    --combinational part: (output logic)
    -------------------------------------------------------
    process (pr_state, entry)
    begin
        case pr_state is
            when S_CAPTURE_0 =>
                ledr <= "0000000000"; 
                nx_state <= S_CAPTURE_1;             
            when S_CAPTURE_1 =>
                ledr <= "0000000001"; 
                nx_state <= S_CAPTURE_2;                
            when S_CAPTURE_2 =>
                ledr <= "0000000010"; 
                nx_state <= S_CAPTURE_3;                
            when S_CAPTURE_3 =>
                ledr <= "0000000100"; 
                nx_state <= S_CHECK;               
            when S_PASS  =>
                ledr <=  "1111111111";
                nx_state <= pr_state;             
            when S_LOCK  =>
                ledr <= "0001111000"; 
                nx_state <= S_CAPTURE_0;
                counter_limit <= clk_freq_HZ * 10;           
            when S_FAIL  =>
                ledr <=  "0011001100";
            when S_CHECK => 
                ledr <= "0000001000";
                if (entry(0)=code0 and entry(1)=code1 and
                   entry(2)=code2 and entry(3)=code3) then
                   nx_state <= S_PASS;
                else
                    nx_state <= S_FAIL;
                end if;           
        end case;
        
        seg_in0 <= to_integer(unsigned(entry(0)));
        seg_in1 <= to_integer(unsigned(entry(1)));
        seg_in2 <= to_integer(unsigned(entry(2)));
        seg_in3 <= to_integer(unsigned(entry(3)));    
    end process;
    


end architecture;