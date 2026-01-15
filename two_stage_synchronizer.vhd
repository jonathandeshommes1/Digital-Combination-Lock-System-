-- Synchronizes asynchronous input signals to the system clock (prevent metastability)
-- Provides reliable button state to debouncer (running at system clock)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity two_stage_synchronizer is
    port (
        clk      : in std_logic;
        rst      : in std_logic;
        async_in : in std_logic;
        sync_out : out std_logic
    );
end two_stage_synchronizer;

architecture Behavioral of two_stage_synchronizer is
    --intermediate signal (1st state_out)
    signal sync_1 : std_logic;
begin
    process (clk, rst)
    begin
        if rst = '0' then
            sync_1  <= '1';
            sync_out <= '1';
        elsif rising_edge(clk) then
            sync_1 <= async_in;
            sync_out <= sync_1;            
        end if;       
    end process;

end Behavioral;
