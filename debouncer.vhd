-- Debounces asynchronous push button input (preventing data race)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity debouncer is
    generic (
        debounce_MS : integer := 10;
        clk_freq_HZ : integer := 50000000
    );
    port (
        clk    : in std_logic;
        rst    : in std_logic;
        btn_in : in std_logic;
        btn_db : out std_logic
    );
end debouncer;

architecture Behavioral of debouncer is
    -- total wait cycles = [ cyles/sec * var(s)] -> ~ 10 ms delay
    constant dbnc_limit : integer := ((clk_freq_HZ * debounce_MS) / 1000);
    
    --hold previous states (debounced state)
    signal btn_state : std_logic := '1';    

begin
    
    --Logic -> checks for stable input (ignores bounces on input) (expects debounce of 10ms)
    process (clk, rst)
        variable counter : integer := 0;
    begin
        if rst = '0' then
            counter   := 0;
            btn_state <= '1'; 
    
        elsif rising_edge(clk) then
            --input changed (start stability check)
            if btn_state /= btn_in then                    
                if counter = dbnc_limit  then 
                    counter := 0;
                    btn_state <= btn_in;    --accept settled state
                else
                    counter := counter + 1;
                end if;       
            else
                counter := 0;                 
            end if;
        end if;  
        btn_db <= btn_state;
    end process;

end Behavioral;
