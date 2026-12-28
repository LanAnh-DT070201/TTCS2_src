library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
-----------------------------------------
entity reg is
generic (n: positive := 8);
port(
 WE : in std_logic; -- write enable
 D : in std_logic_vector(n-1 downto 0);
 Q : out std_logic_vector(n-1 downto 0);
 CLK : in std_logic;
 RESET : in std_logic
 );
end reg;
------------------------------------------
architecture behavioral of reg is
signal Q_sig : std_logic_vector(n-1 downto 0);
begin
 reg_p: process (CLK, RESET)
 begin
 if RESET = '1' then
 Q_sig <= (others => '0');
 elsif CLK = '1' and CLK'event then
 if WE = '1' then
 Q_sig <= D;
 end if;
 end if;
 end process reg_p;
 Q <= Q_sig;
end behavioral;
