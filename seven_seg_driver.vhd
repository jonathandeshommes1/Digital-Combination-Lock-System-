library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity seven_seg_driver is
    port (
        seg_in  : in integer range 0 to 15;
        seg_out : out std_logic_vector(6 downto 0) -- g -> a
    );
end seven_seg_driver;

architecture Behavioral of seven_seg_driver is

begin
    
    process (seg_in)
    begin
        case seg_in is
            when 0 =>  seg_out <= "1000000";
            when 1 =>  seg_out <= "1111001";
            when 2 =>  seg_out <= "0100100";
            when 3 =>  seg_out <= "0110000";
            when 4 =>  seg_out <= "0011001";
            when 5 =>  seg_out <= "0010010";
            when 6 =>  seg_out <= "0000010";
            when 7 =>  seg_out <= "1111000";
            when 8 =>  seg_out <= "0000000";
            when 9 =>  seg_out <= "0010000";
            when 10 => seg_out <= "0111111"; -- "-"
            when others => 
            seg_out <= "1111111";    -- "off"
        end case;
    end process;


end Behavioral;
