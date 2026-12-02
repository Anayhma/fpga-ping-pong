----------------------------------------------------------------------------------
-- Company: 
-- Engineer: Stevie Noel 
-- Design Name: 
-- Module Name: LED_PONG_TB - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: this is the testbench to simulate and verify the two-player
-- Ping-Pong game implemented in LED_PONG.
-- Generates the clock, reset, and player button inputs.
-- Simulates serving, ball movement, successful returns, and missed hits.
-- Verifies score updates, alternating serves, and winning conditions.
-- Checks game-over behavior, LED outputs, and reset functionality.

----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity LED_PONG_TB is
end LED_PONG_TB;

architecture LED_PONG_TB_ARCH of LED_PONG_TB is

    -----------------------------CONSTANTS--
    constant ACTIVE: STD_LOGIC := '1';
    constant CLOCK_PERIOD: time := 10 ns;

    -------------------------------SIGNALS--
    signal reset: STD_LOGIC := '0';
    signal clock: STD_LOGIC := '0';

    signal player_Left: STD_LOGIC := '0';
    signal player_Right: STD_LOGIC := '0';
    signal targetScore: STD_LOGIC_VECTOR(7 downto 0) := x"02";

    signal led: STD_LOGIC_VECTOR(15 downto 0);
    signal score_P_Left: STD_LOGIC_VECTOR(7 downto 0);
    signal score_P_Right: STD_LOGIC_VECTOR(7 downto 0);
    signal gameOver: STD_LOGIC;
    

    signal restartTest: STD_LOGIC := '0';
    signal resetDone: STD_LOGIC := '0';

begin

    ------------------------------------UUT--
    UUT: entity work.LED_PONG
        generic map(
            SPEED_COUNT => 5
        )
        port map(
            reset         => reset,
            clock         => clock,
            Player_Left   => player_Left,
            Player_Right  => player_Right,
            targetScore   => targetScore,
            led           => led,
            score_P_Left  => score_P_Left,
            score_P_Right => score_P_Right,
            gameOver      => gameOver
        );

    ----------------------------DRIVE_CLOCK--
    DRIVE_CLOCK: process is
    begin
        clock <= not ACTIVE;
        wait for CLOCK_PERIOD / 2;

        clock <= ACTIVE;
        wait for CLOCK_PERIOD / 2;
    end process;

    ----------------------------DRIVE_RESET--
    DRIVE_RESET: process is
    begin
        -- Initial reset
        reset <= ACTIVE;
        wait for 17 ns;

        reset <= not ACTIVE;

        -- Wait for final reset request
        wait until restartTest = ACTIVE;
        wait until falling_edge(clock);

        reset <= ACTIVE;
        wait for CLOCK_PERIOD;

        reset <= not ACTIVE;
        resetDone <= ACTIVE;

        wait;
    end process;

    ---------------------------DRIVE_INPUTS--
    DRIVE_INPUTS: process is

        -------------------------PRESS_LEFT--
        procedure PRESS_LEFT is
        begin
            wait until falling_edge(clock);
            player_Left <= ACTIVE;

            wait until falling_edge(clock);
            player_Left <= not ACTIVE;

            wait for 1 ns;
        end procedure;

        ------------------------PRESS_RIGHT--
        procedure PRESS_RIGHT is
        begin
            wait until falling_edge(clock);
            player_Right <= ACTIVE;

            wait until falling_edge(clock);
            player_Right <= not ACTIVE;

            wait for 1 ns;
        end procedure;
        
        -------------------------CHECK_GAME--
        procedure CHECK_GAME(
            constant expectedLED: in STD_LOGIC_VECTOR(15 downto 0);
            constant expectedLeft: in integer;
            constant expectedRight: in integer
        ) is
            variable leftBCD: STD_LOGIC_VECTOR(7 downto 0);
            variable rightBCD: STD_LOGIC_VECTOR(7 downto 0);
        begin
            leftBCD :=
                std_logic_vector(to_unsigned(expectedLeft / 10, 4)) &
                std_logic_vector(to_unsigned(expectedLeft mod 10, 4));

            rightBCD :=
                std_logic_vector(to_unsigned(expectedRight / 10, 4)) &
                std_logic_vector(to_unsigned(expectedRight mod 10, 4));

            assert (led = expectedLED)
                report "Incorrect LED position"
                severity error;

            assert (score_P_Left = leftBCD)
                report "Incorrect left player score"
                severity error;

            assert (score_P_Right = rightBCD)
                report "Incorrect right player score"
                severity error;
        end procedure;

        -----------------------WAIT_FOR_LED--
        procedure WAIT_FOR_LED(
            constant expectedLED: in STD_LOGIC_VECTOR(15 downto 0)
        ) is
            variable cycles: integer := 0;
        begin
            while (led /= expectedLED) and (cycles < 1000) loop
                wait until falling_edge(clock);
                wait for 1 ns;
                cycles := cycles + 1;
            end loop;

            assert (led = expectedLED)
                report "Ball did not reach expected LED"
                severity failure;
        end procedure;

        ----------------------WAIT_FOR_SCORE--
        procedure WAIT_FOR_SCORE(
            constant expectedLeft: in integer;
            constant expectedRight: in integer
        ) is
            variable cycles: integer := 0;
            variable leftBCD: STD_LOGIC_VECTOR(7 downto 0);
            variable rightBCD: STD_LOGIC_VECTOR(7 downto 0);
        begin
            leftBCD :=
                std_logic_vector(to_unsigned(expectedLeft / 10, 4)) &
                std_logic_vector(to_unsigned(expectedLeft mod 10, 4));

            rightBCD :=
                std_logic_vector(to_unsigned(expectedRight / 10, 4)) &
                std_logic_vector(to_unsigned(expectedRight mod 10, 4));

            while ((score_P_Left /= leftBCD) or
                   (score_P_Right /= rightBCD)) and
                  (cycles < 1000) loop

                wait until falling_edge(clock);
                wait for 1 ns;
                cycles := cycles + 1;
            end loop;

            assert (score_P_Left = leftBCD) and
                   (score_P_Right = rightBCD)
                report "Expected score was not reached"
                severity failure;
        end procedure;

    begin

        -- Wait until initial reset finishes
        wait until reset = not ACTIVE;
        wait until falling_edge(clock);
        wait for 1 ns;

        ---------------------------------------------------------TEST 1--
        -- Left player serves first
        report "TEST 1: Initial reset" severity note;

        CHECK_GAME(x"8000", 0, 0);

        assert (gameOver = not ACTIVE)
            report "Game should not be over after reset"
            severity error;

        ---------------------------------------------------------TEST 2--
        -- Left player serves
        report "TEST 2: Left player serves" severity note;

        PRESS_LEFT;

        WAIT_FOR_LED(x"4000");
        CHECK_GAME(x"4000", 0, 0);

        ---------------------------------------------------------TEST 3--
        -- Right player misses the ball
        report "TEST 3: Right player misses" severity note;

        WAIT_FOR_SCORE(1, 0);

        -- Right player should serve next
        WAIT_FOR_LED(x"0001");
        CHECK_GAME(x"0001", 1, 0);

        assert (gameOver = not ACTIVE)
            report "Game ended before a two-point lead"
            severity error;

        ---------------------------------------------------------TEST 4--
        -- Right player serves
        report "TEST 4: Alternating serve" severity note;

        PRESS_RIGHT;

        WAIT_FOR_LED(x"0002");
        CHECK_GAME(x"0002", 1, 0);

        ---------------------------------------------------------TEST 5--
        -- Left player misses, giving right player a point
        report "TEST 5: Left player misses" severity note;

        WAIT_FOR_SCORE(1, 1);

        -- The score is tied, so the game must continue
        assert (gameOver = not ACTIVE)
            report "Game ended at a tied score"
            severity error;

        ---------------------------------------------------------TEST 6--
        -- Left player serves the third round
        report "TEST 6: Left serves again" severity note;

        WAIT_FOR_LED(x"8000");
        CHECK_GAME(x"8000", 1, 1);

        PRESS_LEFT;

        WAIT_FOR_LED(x"4000");

        ---------------------------------------------------------TEST 7--
        -- Right player misses again
        report "TEST 7: Left player scores" severity note;

        WAIT_FOR_SCORE(2, 1);

        assert (gameOver = not ACTIVE)
            report "Game ended without a two-point lead"
            severity error;

        ---------------------------------------------------------TEST 8--
        -- Right player serves the fourth round
        report "TEST 8: Right serves again" severity note;

        WAIT_FOR_LED(x"0001");

        PRESS_RIGHT;

        WAIT_FOR_LED(x"0002");

        -- Hit the ball correctly when it reaches LED15
        WAIT_FOR_LED(x"8000");
        PRESS_LEFT;

        -- Ball should travel back toward the right player
        WAIT_FOR_LED(x"4000");

        -- Right player does not hit
        WAIT_FOR_SCORE(3, 1);

        ---------------------------------------------------------TEST 9--
        -- Left player wins 3-1:
        -- target score reached and lead is two
        report "TEST 9: Winning condition" severity note;

        assert (gameOver = ACTIVE)
            report "Game should be over at 3-1"
            severity error;

        
        --------------------------------------------------------TEST 10--
        -- Winner's four LEDs should light up
        report "TEST 10: Victory LEDs" severity note;

        WAIT_FOR_LED(x"F000");
        CHECK_GAME(x"F000", 3, 1);

        --------------------------------------------------------TEST 11--
        -- Game should stay over
        report "TEST 11: Game over holds" severity note;

        wait for 20 * CLOCK_PERIOD;

        CHECK_GAME(x"F000", 3, 1);

        assert (gameOver = ACTIVE)
            report "Game over signal should remain active"
            severity error;

        --------------------------------------------------------TEST 12--
        -- Reset the game
        report "TEST 12: Final reset" severity note;

        restartTest <= ACTIVE;

        wait until resetDone = ACTIVE;
        wait for 1 ns;

        CHECK_GAME(x"8000", 0, 0);

        assert (gameOver = not ACTIVE)
            report "Game over should clear after reset"
            severity error;

        -------------------------------FINISH--
        report "ALL PING PONG TESTS COMPLETED"
            severity note;

        wait;

    end process;

end LED_PONG_TB_ARCH;
