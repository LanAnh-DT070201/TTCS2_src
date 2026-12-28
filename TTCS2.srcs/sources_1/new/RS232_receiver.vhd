library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;
-----------------------------------------
entity RS232_receiver is
generic (n: positive := 8);
port(
 Rx : in std_logic;
 data_out : out std_logic_vector(7 downto 0);
 CLK : in std_logic;
 nRESET : in std_logic
 );
end RS232_receiver;
------------------------------------------
architecture behavioral of RS232_receiver is
signal RESET : std_logic;
signal clk16 : std_logic;
signal shift_enable : std_logic;
signal shift_value : std_logic_vector(7 downto 0);
signal cnt_bit_reset : std_logic;
signal cnt_bit_enable : std_logic;
signal cnt_bit : std_logic_vector (3 downto 0);
signal cnt16_reset : std_logic;
signal cnt16_enable : std_logic;
signal cnt16 : std_logic_vector (3 downto 0);
signal data_reg_WE : std_logic;

signal reg_A          : std_logic_vector(7 downto 0);
signal byte_sel       : std_logic := '0'; -- '0' là đang chờ số A, '1' là đang chờ số B
signal sum_out        : std_logic_vector(7 downto 0) := (others => '0');
----------------------------------------------------
component clk_div is
GENERIC(baudDivide : std_logic_vector(8 downto 0) := "101000100");
 PORT(
 clk : in std_logic;
 clk16 : inout Std_logic
 );
end component;
----------------------------------------------------
component reg is
generic (n: positive := 8);
 port(
 WE : in std_logic;
 D : in std_logic_vector(n-1 downto 0);
 Q : out std_logic_vector(n-1 downto 0);
 CLK : in std_logic;
 RESET : in std_logic
 );
end component;
----------------------------------------------------
component counter IS
 GENERIC (n : Positive := 3);
 PORT(
 clk : in std_logic;
 reset : in std_logic;
 clock_enable : in std_logic;
 count_out : out std_logic_vector((n-1) DOWNTO 0)
 );
END component;
----------------------------------------------------
component shifter is
 generic (n : positive := 8);
 port (clk : in std_logic;
 RESET : in std_logic;
 Rx : in std_logic;
 shift_enable : in std_logic;
 shift_value : inout std_logic_vector(n-1 downto 0)
 );
end component;
----------------------------------------------------
component fsm is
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
end component;
----------------------------------------------------
begin
 RESET <= not nRESET;
 finish_state_machine:
 component fsm
 port map (
 RESET, Rx, cnt16, cnt_bit, clk16,
 cnt_bit_reset, cnt_bit_enable, cnt16_reset,
 cnt16_enable, shift_enable, data_reg_WE
 );
 clock_divide16:
 component clk_div generic map ("101000100") 
 port map (clk, clk16);
 receive_reg:
 component shifter generic map (8)
 port map (clk16, RESET, Rx, shift_enable,
shift_value);

 counter16:
 component counter generic map (4)
 port map (clk16, cnt16_reset, cnt16_enable, cnt16);
 counter_bit:
 component counter generic map (4)
 port map (clk16, cnt_bit_reset, cnt_bit_enable,
cnt_bit);
 xu_ly_cong: process (clk16, RESET)
    begin
        if RESET = '1' then
            reg_A <= (others => '0');
            sum_out <= (others => '0');
            byte_sel <= '0';
        elsif clk16 = '1' and clk16'event then
            if data_reg_WE = '1' then  -- Khi FSM báo đã bắt thành công 1 byte từ dây Rx
                if byte_sel = '0' then
                    -- Trạng thái đang chờ số a: Cất dữ liệu vào reg_A
                    reg_A <= shift_value;
                    byte_sel <= '1';   -- Lật cờ sang trạng thái chờ số b
                else
                    -- Trạng thái đang chờ số b: Lấy dữ liệu mới cộng với số a đã cất
                    sum_out <= reg_A + shift_value;
                    byte_sel <= '0';   -- Lật cờ quay lại chờ số a cho chu kỳ mới
                end if;
            end if;
        end if;
    end process xu_ly_cong;
    
    data_out <= sum_out;
end behavioral;
