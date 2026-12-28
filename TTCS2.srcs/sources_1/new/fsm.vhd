LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
-----------------------------------------
ENTITY fsm IS
 PORT(
 RESET : in std_logic;
 Rx : in std_logic;
 cnt16 : in std_logic_vector (3 downto 0);
 cnt_bit : in std_logic_vector (3 downto 0);
 clk16 : in std_logic;
 cnt_bit_reset : out std_logic;
 cnt_bit_enable : out std_logic;
 cnt16_reset : out std_logic;
 cnt16_enable : out std_logic;
 shift_enable : out std_logic;
 data_reg_WE : out std_logic
 );
END fsm;
-----------------------------------------
architecture rtl of fsm is
signal Rx_reg : std_logic;
signal state : std_logic_vector (1 downto 0);
constant Idle_state : std_logic_vector (1 downto 0) := "00";
constant start_frame_state : std_logic_vector (1 downto 0) := "01";
constant receive_state : std_logic_vector (1 downto 0) := "10";
Begin
 reg_RX: process (clk16)
 begin
 if clk16 = '1' and clk16'event then
 Rx_reg <= Rx;
 end if;
 end process reg_RX;
 receiving: process (clk16, Rx, RESET, Rx_reg)
 begin
 if RESET = '1' then
 state <= Idle_state;
 elsif clk16 = '1' and clk16'event then
 case state is
 when Idle_state =>
 cnt16_reset <= '0';
 data_reg_WE <= '0';
 cnt_bit_reset <= '0';
 if Rx = '0' and Rx_reg = '1' then
 state <= start_frame_state;
 cnt16_enable <= '1';
 cnt16_reset <= '1';
 end if;
 when start_frame_state =>
 cnt16_reset <= '0';
 if cnt16 = "0101" then
 if Rx = '0' then
 cnt16_enable <= '1';
 cnt16_reset <= '1';
 cnt_bit_reset <= '1';
 state <= receive_state;
 else
 cnt16_enable <= '0';
 state <= Idle_state;
 end if;
 end if;
 when receive_state =>
 cnt_bit_reset <= '0';
 cnt16_reset <= '0';
 if cnt16 = "1110" then -- Fix du lieu tren Rx
 cnt_bit_enable <= '1';
 shift_enable <= '1';
 else
 cnt_bit_enable <= '0';
 shift_enable <= '0';
 end if;
 if cnt_bit = "1000" then -- nhan den bit thu 8
 data_reg_WE <= '1';
 cnt16_enable <= '0';
 cnt16_reset <= '1';
 cnt_bit_enable <= '0';
 cnt_bit_reset <= '1';
 shift_enable <= '0';
 state <= Idle_state;
 end if;
 when others =>
 cnt16_enable <= '0';
 cnt_bit_enable <= '0';
 shift_enable <= '0';
 state <= Idle_state;
 end case;
 end if;
 end process receiving;
end rtl;