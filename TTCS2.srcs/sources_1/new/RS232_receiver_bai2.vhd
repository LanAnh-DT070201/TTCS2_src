library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity RS232_receiver is
    generic (n: positive := 8);
    port(
        Rx       : in std_logic;
        data_out : out std_logic_vector(3 downto 0);
        CLK      : in std_logic;
        RESET    : in std_logic -- Nối nút BTN0 (chân D9 trên Arty A7, nhấn = '1')
    );
end RS232_receiver;

architecture behavioral of RS232_receiver is
    signal clk16          : std_logic;
    signal shift_enable   : std_logic;
    signal shift_value    : std_logic_vector(7 downto 0);
    signal cnt_bit_reset  : std_logic;
    signal cnt_bit_enable : std_logic;
    signal cnt_bit        : std_logic_vector (3 downto 0);
    signal cnt16_reset    : std_logic;
    signal cnt16_enable   : std_logic;
    signal cnt16          : std_logic_vector (3 downto 0);
    signal data_reg_WE    : std_logic;

    type state_type is (S_IDLE, S_E1, S_N, S_T, S_E2, S_MATCH);
    signal current_state : state_type := S_IDLE;
    signal timer         : integer range 0 to 800000 := 0;
    signal led_reg       : std_logic_vector(3 downto 0) := (others => '0');

    component clk_div is
        GENERIC(baudDivide : std_logic_vector(8 downto 0) := "101000100");
        PORT(
            clk   : in std_logic;
            clk16 : inout Std_logic
        );
    end component;

    component counter IS
        GENERIC (n : Positive := 3);
        PORT(
            clk          : in std_logic;
            reset        : in std_logic;
            clock_enable : in std_logic;
            count_out    : out std_logic_vector((n-1) DOWNTO 0)
        );
    END component;

    component shifter is
        generic (n : positive := 8);
        port (
            clk          : in std_logic;
            RESET        : in std_logic;
            Rx           : in std_logic;
            shift_enable : in std_logic;
            shift_value  : inout std_logic_vector(n-1 downto 0)
        );
    end component;

    component fsm is
        PORT(
            RESET          : in std_logic;
            Rx             : in std_logic;
            cnt16          : in std_logic_vector (3 downto 0);
            cnt_bit        : in std_logic_vector (3 downto 0);
            clk16          : in std_logic;
            cnt_bit_reset  : out std_logic;
            cnt_bit_enable : out std_logic;
            cnt16_reset    : out std_logic;
            cnt16_enable   : out std_logic;
            shift_enable   : out std_logic;
            data_reg_WE    : out std_logic
        );
    end component;

begin
    finish_state_machine: component fsm
        port map (
            RESET, Rx, cnt16, cnt_bit, clk16,
            cnt_bit_reset, cnt_bit_enable, cnt16_reset,
            cnt16_enable, shift_enable, data_reg_WE
        );

    clock_divide16: component clk_div
        generic map ("101000100")
        port map (CLK, clk16);

    receive_reg: component shifter
        generic map (8)
        port map (clk16, RESET, Rx, shift_enable, shift_value);

    counter16: component counter
        generic map (4)
        port map (clk16, cnt16_reset, cnt16_enable, cnt16);

    counter_bit: component counter
        generic map (4)
        port map (clk16, cnt_bit_reset, cnt_bit_enable, cnt_bit);

    process(clk16, RESET)
    begin
        if RESET = '1' then
            current_state <= S_IDLE;
            timer <= 0;
            led_reg <= (others => '0');
        elsif rising_edge(clk16) then
            
            -- 1. KHI ĐÃ GÕ ĐÚNG CHỮ "ENTER": SÁNG HẾT 4 LED TRONG 5 GIÂY
            if current_state = S_MATCH then
                led_reg <= "1111";
                if timer < 769230 then
                    timer <= timer + 1;
                else
                    timer <= 0;
                    current_state <= S_IDLE;
                    led_reg <= (others => '0'); -- Hết 5 giây -> tự tắt hết
                end if;

                -- Nếu đang sáng 5s mà người dùng bấm phím số mới thì thoát chế độ đếm 5s
                if data_reg_WE = '1' then
                    timer <= 0;
                    current_state <= S_IDLE;
                    case shift_value is
                        when x"31" => led_reg <= "0001";
                        when x"32" => led_reg <= "0010";
                        when x"33" => led_reg <= "0100";
                        when x"34" => led_reg <= "1000";
                        when x"30" => led_reg <= "0000";
                        when others => null;
                    end case;
                end if;

            -- 2. TRẠNG THÁI BÌNH THƯỜNG: VỪA BẮT PHÍM 1-2-3-4 VỪA DÒ CHỮ "ENTER"
            else
                if data_reg_WE = '1' then
                    -- Xử lý bật/tắt độc lập từng LED khi bấm 1, 2, 3, 4 hoặc 0
                    case shift_value is
                        when x"31" => led_reg(0) <= not led_reg(0); -- Phím '1' -> đảo LD4
                        when x"32" => led_reg(1) <= not led_reg(1); -- Phím '2' -> đảo LD5
                        when x"33" => led_reg(2) <= not led_reg(2); -- Phím '3' -> đảo LD6
                        when x"34" => led_reg(3) <= not led_reg(3); -- Phím '4' -> đảo LD7
                        when x"30" => led_reg <= "0000";            -- Phím '0' -> tắt hết
                        when others => null;
                    end case;

                    -- Máy trạng thái dò chuỗi ký tự "ENTER"
                    case current_state is
                        when S_IDLE =>
                            if shift_value = x"45" then current_state <= S_E1; end if; -- 'E'
                        when S_E1 =>
                            if shift_value = x"4E" then current_state <= S_N;     -- 'N'
                            elsif shift_value = x"45" then current_state <= S_E1;
                            else current_state <= S_IDLE; end if;
                        when S_N =>
                            if shift_value = x"54" then current_state <= S_T;     -- 'T'
                            elsif shift_value = x"45" then current_state <= S_E1;
                            else current_state <= S_IDLE; end if;
                        when S_T =>
                            if shift_value = x"45" then current_state <= S_E2;    -- 'E'
                            else current_state <= S_IDLE; end if;
                        when S_E2 =>
                            if shift_value = x"52" then current_state <= S_MATCH; -- 'R' -> Sáng hết!
                            elsif shift_value = x"45" then current_state <= S_E1;
                            else current_state <= S_IDLE; end if;
                        when others =>
                            current_state <= S_IDLE;
                    end case;
                end if;
            end if;

        end if;
    end process;

    data_out <= led_reg;
end behavioral;