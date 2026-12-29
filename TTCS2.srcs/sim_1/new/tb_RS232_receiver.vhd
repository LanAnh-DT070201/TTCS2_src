library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_RS232_receiver is
end tb_RS232_receiver;

architecture Behavioral of tb_RS232_receiver is
    -- Khai bao component trung voi module dinh trong bao cao
    component RS232_receiver
        Port (
            CLK      : in  std_logic;
            RESET    : in  std_logic;
            Rx       : in  std_logic;
            data_out : out std_logic_vector(3 downto 0)
        );
    end component;

    -- Tin hieu mo phong
    signal CLK      : std_logic := '0';
    signal RESET    : std_logic := '0';
    signal Rx       : std_logic := '1'; -- Muc nghi UART la '1'
    signal data_out : std_logic_vector(3 downto 0);

    -- Hang so thoi gian: 100 MHz -> T_clk = 10 ns; 9600 bps -> T_bit = 104.167 us
    constant CLK_PERIOD : time := 10 ns;
    constant BIT_PERIOD : time := 104167 ns;

    -- Thu tuc (procedure) gui 1 byte theo chuan UART 8N1 (LSB first)
    procedure send_uart_byte(
        constant data_byte : in std_logic_vector(7 downto 0);
        signal tx_line     : out std_logic
    ) is
    begin
        -- 1. Start bit (muc '0')
        tx_line <= '0';
        wait for BIT_PERIOD;

        -- 2. 8 Data bits (LSB truoc: bit 0 -> bit 7)
        for i in 0 to 7 loop
            tx_line <= data_byte(i);
            wait for BIT_PERIOD;
        end loop;

        -- 3. Stop bit (muc '1')
        tx_line <= '1';
        wait for BIT_PERIOD;
    end procedure;

begin
    -- Khoi tao DUT (Device Under Test)
    uut: RS232_receiver
        port map (
            CLK      => CLK,
            RESET    => RESET,
            Rx       => Rx,
            data_out => data_out
        );

    -- Tao xung nhip he thong 100 MHz
    clk_process: process
    begin
        CLK <= '0';
        wait for CLK_PERIOD / 2;
        CLK <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- Kich ban kiem thu (Stimulus)
    stim_proc: process
    begin
        -- Ca 1: Reset he thong (BTN0 tich cuc muc cao '1')
        RESET <= '1';
        wait for 50 us;
        RESET <= '0';
        wait for 100 us;

        -- Ca 2: Gui lan luot ky tu '1' (0x31), '2' (0x32), '3' (0x33), '4' (0x34)
        send_uart_byte(x"31", Rx); -- Ky vong: data_out = "0001" (sang LD4)
        wait for 200 us;

        send_uart_byte(x"32", Rx); -- Ky vong: data_out = "0011" (sang LD4, LD5)
        wait for 200 us;

        send_uart_byte(x"33", Rx); -- Ky vong: data_out = "0111"
        wait for 200 us;

        send_uart_byte(x"34", Rx); -- Ky vong: data_out = "1111"
        wait for 200 us;

        -- Ca 3: Gui '2' de dao trang thai LD5 (tat LD5)
        send_uart_byte(x"32", Rx); -- Ky vong: data_out = "1101"
        wait for 200 us;

        -- Ca 4: Gui '0' (0x30) de tat het LED
        send_uart_byte(x"30", Rx); -- Ky vong: data_out = "0000"
        wait for 200 us;

        -- Ca 5: Gui chuoi "ENTER" (0x45, 0x4E, 0x54, 0x45, 0x52)
        send_uart_byte(x"45", Rx); -- 'E'
        send_uart_byte(x"4E", Rx); -- 'N'
        send_uart_byte(x"54", Rx); -- 'T'
        send_uart_byte(x"45", Rx); -- 'E'
        send_uart_byte(x"52", Rx); -- 'R' -> Ky vong: data_out len "1111" ngay sau bit Stop

        wait for 2 ms; -- Cho quan sat trang thai bat 4 LED
        assert false report "Mo phong hoan tat!" severity failure;
    end process;
end Behavioral;