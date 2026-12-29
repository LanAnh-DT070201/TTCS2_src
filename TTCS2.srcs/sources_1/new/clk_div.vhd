LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

ENTITY clk_div IS
    GENERIC(baudDivide : std_logic_vector(8 downto 0) := "101000100");
    PORT(
        clk   : in    std_logic;
        clk16 : inout std_logic
    );
END clk_div;

ARCHITECTURE rtl OF clk_div IS
    SIGNAL cnt_div   : std_logic_vector(8 DOWNTO 0) := (others => '0');
    SIGNAL clk16_int : std_logic := '0';
BEGIN
    process (clk)
    begin
        if rising_edge(clk) then
            if cnt_div = baudDivide then
                cnt_div   <= (others => '0');
                clk16_int <= not clk16_int;
            else
                cnt_div <= cnt_div + 1;
            end if;
        end if;
    end process;

    clk16 <= clk16_int;
END rtl;