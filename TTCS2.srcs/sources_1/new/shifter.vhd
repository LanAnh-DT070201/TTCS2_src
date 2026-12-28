LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY shifter IS
    GENERIC (n : positive := 8);
    PORT (
        clk          : in    std_logic;
        RESET        : in    std_logic;
        Rx           : in    std_logic;
        shift_enable : in    std_logic;
        shift_value  : inout std_logic_vector(n-1 downto 0)
    );
END shifter;

ARCHITECTURE rtl OF shifter IS
    SIGNAL shift_reg : std_logic_vector(n-1 downto 0) := (others => '0');
BEGIN
    PROCESS (clk, RESET)
    BEGIN
        IF RESET = '1' THEN
            shift_reg <= (others => '0');
        ELSIF rising_edge(clk) THEN
            IF shift_enable = '1' THEN
                shift_reg <= Rx & shift_reg(n-1 downto 1);
            END IF;
        END IF;
    END PROCESS;

    shift_value <= shift_reg;
END rtl;