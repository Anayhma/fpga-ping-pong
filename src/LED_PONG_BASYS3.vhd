----------------------------------------------------------------------------------
-- Company: 
-- Engineer: Stevie Noel 
-- Module Name: LED_PONG_BASYS3 - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: Connects the two-player Ping-Pong game to the Basys3 FPGA.
-- Instantiates LED_PONG to control the game operation.
-- Instantiates SevenSegmentDriver to display both players' scores.
-- Connects the FPGA clock, push buttons, switches, and LEDs.
-- Processes button inputs to detect individual player presses.
-- Uses eight switches to select the target winning score.
-- Displays the moving ball and the winning player's LEDs.
-- Activates the victory display when the game ends. 
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity LED_PONG_BASYS3 is
    port(
        clk  : in std_logic;
        btnL : in std_logic;
        btnR : in std_logic;
        btnD : in std_logic;

        sw   : in std_logic_vector(7 downto 0);

        led  : out std_logic_vector(15 downto 0);
        seg  : out std_logic_vector(6 downto 0);
        an   : out std_logic_vector(3 downto 0)
    );
end LED_PONG_BASYS3;

architecture LED_PONG_BASYS3_ARCH of LED_PONG_BASYS3 is

    ------------CONSTANTS--
    constant ACTIVE: std_logic := '1';


    -------LED_PONG COMPONENT--
    component LED_PONG is
        generic(
            SPEED_COUNT: positive := 10000000
        );
        port(
            reset:          in std_logic;
            clock:          in std_logic;
            Player_Left:    in std_logic;
            Player_Right:   in std_logic;
            targetScore:    in std_logic_vector(7 downto 0);

            led:            out std_logic_vector(15 downto 0);
            score_P_Left:   out std_logic_vector(7 downto 0);
            score_P_Right:  out std_logic_vector(7 downto 0);
            gameOver:       out std_logic
        );
    end component;

    -------------------SEVEN-SEGMENT COMPONENT--
    component SEVEN_SEGMENT is
        port(
            reset:     in std_logic;
            clock:     in std_logic;

            digit3:    in std_logic_vector(3 downto 0);
            digit2:    in std_logic_vector(3 downto 0);
            digit1:    in std_logic_vector(3 downto 0);
            digit0:    in std_logic_vector(3 downto 0);

            blank3:    in std_logic;
            blank2:    in std_logic;
            blank1:    in std_logic;
            blank0:    in std_logic;

            gameOver:  in std_logic;

            sevenSegs: out std_logic_vector(6 downto 0);
            anodes:    out std_logic_vector(3 downto 0)
        );
    end component;


    --------------------CLOCK AND RESET SIGNALS--
    signal clock: std_logic;
    signal reset: std_logic;


    ------------------------BUTTON INPUT SIGNALS--
    signal player_Left:  std_logic;
    signal player_Right: std_logic;


    -----------------------------DISPLAY SIGNALS--
    signal score_P_Left:  std_logic_vector(7 downto 0);
    signal score_P_Right: std_logic_vector(7 downto 0);

    signal gameOver:      std_logic;

    signal blankLeft:  std_logic;
    signal blankRight: std_logic;

begin

    ------------------------------PING PONG GAME--
    UUT: LED_PONG
        generic map(
            SPEED_COUNT => 10000000
        )
        port map(
            reset         => reset,
            clock         => clock,
            Player_Left   => player_Left,
            Player_Right  => player_Right,
            targetScore   => sw,

            led           => led,
            score_P_Left  => score_P_Left,
            score_P_Right => score_P_Right,
            gameOver      => gameOver
        );


    ----------------BLANKING CONTROL-
    BLANK_LEFT: with score_P_Left(7 downto 4) select
        blankLeft <= ACTIVE       when "0000",
                     (not ACTIVE) when others;
    
    BLANK_RIGHT: with score_P_Right(7 downto 4) select
        blankRight <= ACTIVE       when "0000",
                      (not ACTIVE) when others;
    

    ----------------SEVEN-SEGMENT DISPLAY MODULE--
    SEG_UUT: SEVEN_SEGMENT
        port map(
            reset     => reset,
            clock     => clock,

            digit3    => score_P_Left(7 downto 4),
            digit2    => score_P_Left(3 downto 0),
            digit1    => score_P_Right(7 downto 4),
            digit0    => score_P_Right(3 downto 0),

            blank3    => blankLeft,
            blank2    => not ACTIVE,
            blank1    => blankRight,
            blank0    => not ACTIVE,

            gameOver  => gameOver,

            sevenSegs => seg,
            anodes    => an
        );


    ---------------CLOCK AND RESET CONNECTIONS--
    clock <= clk;
    reset <= btnD;
    ----------BUTTON INPUT PROCESSING--
    CLEAN_INPUT: process(reset, clock)

        variable leftInputs:  std_logic_vector(3 downto 0);
        variable rightInputs: std_logic_vector(3 downto 0);

        variable leftHeld:  std_logic;
        variable rightHeld: std_logic;

    begin

        if (reset = ACTIVE) then

            player_Left <= not ACTIVE;
            player_Right <= not ACTIVE;

            leftInputs := (others => not ACTIVE);
            rightInputs := (others => not ACTIVE);

            leftHeld := not ACTIVE;
            rightHeld := not ACTIVE;

        elsif rising_edge(clock) then

            -- Shift button inputs into buffers
            leftInputs := btnL & leftInputs(3 downto 1);
            rightInputs := btnR & rightInputs(3 downto 1);

            -- No button pulse
            player_Left <= not ACTIVE;
            player_Right <= not ACTIVE;

            -- Left player button
            if (leftInputs = (3 downto 0 => ACTIVE)) then

                if (leftHeld = not ACTIVE) then
                    player_Left <= ACTIVE;
                    leftHeld := ACTIVE;
                end if;

            elsif (leftInputs = (3 downto 0 => not ACTIVE)) then
                leftHeld := not ACTIVE;
            end if;

            -- Right player button
            if (rightInputs = (3 downto 0 => ACTIVE)) then

                if (rightHeld = not ACTIVE) then
                    player_Right <= ACTIVE;
                    rightHeld := ACTIVE;
                end if;

            elsif (rightInputs = (3 downto 0 => not ACTIVE)) then
                rightHeld := not ACTIVE;
            end if;

        end if;

    end process;

end LED_PONG_BASYS3_ARCH;

