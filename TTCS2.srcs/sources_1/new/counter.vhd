LIBRARY ieee;
USE ieee.Std_logic_1164.ALL;
USE ieee.Std_logic_unsigned.ALL;
-------------------------------------------------
ENTITY counter IS
 GENERIC(n : Positive := 3);
 PORT(
 clk : in std_logic;
 reset : in std_logic;
 clock_enable : in std_logic;
 count_out : out std_logic_vector((n-1) DOWNTO 0)
 );
END counter;
-------------------------------------------------
ARCHITECTURE rtl OF counter IS
 SIGNAL cnt : std_logic_vector((n-1) DOWNTO 0);
BEGIN
 PROCESS (clk, reset)
 BEGIN
 if reset = '1' then
 cnt <= (others =>'0');
 elsif rising_edge(clk) then
 if clock_enable = '1' then
 cnt <= cnt + 1;
 end if;
 end if;
 END PROCESS;
 count_out <= cnt;
END rtl;