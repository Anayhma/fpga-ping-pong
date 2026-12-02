----------------------------------------------------------------------------------
-- Company: 
-- Engineer: Stevie Noel
-- Module Name: LED_PONG  
-- Description: This is a two-player Ping-Pong game using 16 LEDs.
--     The ball moves one LED at a time between the left and right players.
--     The left player serves first after reset.
--     Players must press their button when the ball reaches their side.
--     Pressing too early or missing the ball causes the player to lose
--     the round, and the opponent earns one point.
--     The serve alternates between players after each round,
--     regardless of who scored.
--     The ball speed increases as the game progresses.
--     The game ends when a player reaches the target score
--     and leads the opponent by at least two points.
--     The winning player's four outer LEDs illuminate.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity LED_PONG is
    generic( SPEED_COUNT: positive := 10000000 );

    Port (
        reset:         in STD_LOGIC;
        clock:         in STD_LOGIC;
        Player_Left:   in STD_LOGIC;
        Player_Right:  in STD_LOGIC;
        targetScore:   in STD_LOGIC_VECTOR(7 downto 0);
        
        led:           out STD_LOGIC_VECTOR(15 downto 0);
        score_P_Left:  out STD_LOGIC_VECTOR(7 downto 0);
        score_P_Right: out STD_LOGIC_VECTOR(7 downto 0);
        gameOver      : out STD_LOGIC
    );
end LED_PONG;

architecture LED_PONG_ARCH of LED_PONG is
    
    type T_Game_State is ( SERVE_LEFT, SERVE_RIGHT,
                           MOVE_LEFT, MOVE_RIGHT,
                           WAIT_LEFT_HIT, WAIT_RIGHT_HIT,
                           GAME_OVER);

     ---------------CONSTANTS--
    constant ACTIVE: STD_LOGIC := '1';

    constant MIN_SPEED: positive := SPEED_COUNT / 5 + 1;
    constant SPEED_STEP: positive := SPEED_COUNT / 20 + 1;
    constant HIT_COUNT: positive := SPEED_COUNT * 3;
    
    -----------SIGNALS--
    
    -- State machine
    signal currentState: t_Game_State;
    signal nextState: t_Game_State;

    -- Player button enables
    signal player_Left_En: STD_LOGIC;
    signal player_Right_En: STD_LOGIC;

    -- Speed control
    signal speedCount: integer range 0 to SPEED_COUNT-1;
    signal currentSpeed: integer range MIN_SPEED to SPEED_COUNT
                         := SPEED_COUNT;
    signal move_En: STD_LOGIC;
    signal timerClear: STD_LOGIC;

    -- Hit window
    signal hitCount: integer range 0 to HIT_COUNT-1;
    signal hitExpired: STD_LOGIC;

    -- Ball position
    signal ballPosition: integer range 0 to 15;

    -- Score enables
    signal leftScoreEn: STD_LOGIC;
    signal rightScoreEn: STD_LOGIC;

    -- Player scores
    signal leftScore: integer range 0 to 99 := 0;
    signal rightScore: integer range 0 to 99 := 0;

    -- Winning target
    signal winningScore: integer range 1 to 99;

    -- Alternating serve
    signal serveTurn: STD_LOGIC;

    -- Winning conditions
    signal leftWinsNext: STD_LOGIC;
    signal rightWinsNext: STD_LOGIC;

    -- Winner: '1' = left, '0' = right
    signal winner: STD_LOGIC := '0';
  
                                       
begin
     --------------PLAYER_LEFT_HIT--
    PLAYER_LEFT_HIT: process(Player_Left)
    begin
        player_Left_En <= not ACTIVE;

        if (Player_Left = ACTIVE) then
            player_Left_En <= ACTIVE;
        end if;
    end process;

    -------PLAYER_RIGHT_HIT--
    PLAYER_RIGHT_HIT: process(Player_Right)
    begin
        player_Right_En <= not ACTIVE;

        if (Player_Right = ACTIVE) then
            player_Right_En <= ACTIVE;
        end if;
    end process;
    
    TARGET_SCORE: process(targetScore)
        variable tens: integer;
        variable ones: integer;
        variable value: integer;
    begin
        tens := to_integer(unsigned(targetScore(7 downto 4)));
        ones := to_integer(unsigned(targetScore(3 downto 0)));
        
        if (tens <= 9) and (ones <= 9) then
            value := tens * 10 + ones;
                
                if (value = 0) then 
                    winningScore <= 1;
                    
                else winningScore <= value;
                end if;
                 
        else  winningScore <= 99;
        end if;
        
    end process;
    
    PONG_REG: process(reset, clock)
    begin
        if(reset = ACTIVE) then
            currentState <= SERVE_LEFT;
            
        elsif rising_edge(clock) then
            currentState <= nextState;
        end if;
    end process;
    
   ---------------WIN_CONDITION--       
   leftWinsNext <= ACTIVE when
     (leftScore < 99) and
        (leftScore + 1 >= winningScore) and
        (leftScore + 1 >= rightScore + 2)
    else not ACTIVE;
    
    rightWinsNext <= ACTIVE when
        (rightScore < 99) and
        (rightScore + 1 >= winningScore) and
        (rightScore + 1 >= leftScore + 2)
    else not ACTIVE;
  
    PONG_TANS: process (currentState, ballPosition, player_Left_En,
                        player_Right_En, hitExpired, serveTurn,
                        leftWinsNext, rightWinsNext)
    begin
        nextState <= currentState;
        leftScoreEn <= not ACTIVE;
        rightScoreEn <= not ACTIVE;

        case currentState is

            ------------SERVE_LEFT--
            when SERVE_LEFT =>

                if (player_Left_En = ACTIVE) then
                    nextState <= MOVE_RIGHT;
                end if;

            ---------------------SERVE_RIGHT--
            when SERVE_RIGHT =>

                if (player_Right_En = ACTIVE) then
                    nextState <= MOVE_LEFT;
                end if;

            ----------------------MOVE_RIGHT--
            when MOVE_RIGHT =>

                -- Right player presses too early
                if (player_Right_En = ACTIVE) and
                   (ballPosition > 0) then

                    leftScoreEn <= ACTIVE;

                    if (leftWinsNext = ACTIVE) then
                        nextState <= GAME_OVER;

                    elsif (serveTurn = ACTIVE) then
                        nextState <= SERVE_LEFT;

                    else
                        nextState <= SERVE_RIGHT;
                    end if;

                -- Ball reaches LED0
                elsif (ballPosition = 0) then

                    if (player_Right_En = ACTIVE) then
                        nextState <= MOVE_LEFT;
                    else
                        nextState <= WAIT_RIGHT_HIT;
                    end if;

                end if;

            -------------------WAIT_RIGHT_HIT--
            when WAIT_RIGHT_HIT =>

                -- Right player hits while LED0 is lit
                if (player_Right_En = ACTIVE) and
                   (hitExpired /= ACTIVE) then

                    nextState <= MOVE_LEFT;

                -- Right player misses the hit window
                elsif (hitExpired = ACTIVE) then

                    leftScoreEn <= ACTIVE;

                    if (leftWinsNext = ACTIVE) then
                        nextState <= GAME_OVER;

                    elsif (serveTurn = ACTIVE) then
                        nextState <= SERVE_LEFT;

                    else
                        nextState <= SERVE_RIGHT;
                    end if;

                end if;

            -----------------------MOVE_LEFT--
            when MOVE_LEFT =>

                -- Left player presses too early
                if (player_Left_En = ACTIVE) and
                   (ballPosition < 15) then

                    rightScoreEn <= ACTIVE;

                    if (rightWinsNext = ACTIVE) then
                        nextState <= GAME_OVER;

                    elsif (serveTurn = ACTIVE) then
                        nextState <= SERVE_LEFT;

                    else
                        nextState <= SERVE_RIGHT;
                    end if;

                -- Ball reaches LED15
                elsif (ballPosition = 15) then

                    if (player_Left_En = ACTIVE) then
                        nextState <= MOVE_RIGHT;
                    else
                        nextState <= WAIT_LEFT_HIT;
                    end if;

                end if;

            --------------------WAIT_LEFT_HIT--
            when WAIT_LEFT_HIT =>

                -- Left player hits while LED15 is lit
                if (player_Left_En = ACTIVE) and
                   (hitExpired /= ACTIVE) then

                    nextState <= MOVE_RIGHT;

                -- Left player misses the hit window
                elsif (hitExpired = ACTIVE) then

                    rightScoreEn <= ACTIVE;

                    if (rightWinsNext = ACTIVE) then
                        nextState <= GAME_OVER;

                    elsif (serveTurn = ACTIVE) then
                        nextState <= SERVE_LEFT;

                    else
                        nextState <= SERVE_RIGHT;
                    end if;

                end if;

          ------GAME_OVER--
            when GAME_OVER =>
                nextState <= GAME_OVER;

        end case;
    end process;
    
----------------------------SPEED_DRIVER--
    SPEED_DRIVER: process(clock, reset)
    begin
        if (reset = ACTIVE) then
            speedCount <= 0;
            move_En <= not ACTIVE;
            currentSpeed <= SPEED_COUNT;

        elsif rising_edge(clock) then
            move_En <= not ACTIVE;

            -- Increase ball speed after each round
            if (leftScoreEn = ACTIVE) or
               (rightScoreEn = ACTIVE) then

                if (currentSpeed > MIN_SPEED + SPEED_STEP) then
                    currentSpeed <= currentSpeed - SPEED_STEP;
                else
                    currentSpeed <= MIN_SPEED;
                end if;
            end if;

            -- Control ball movement timing
            if (timerClear = ACTIVE) then
                speedCount <= 0;

            elsif (speedCount >= currentSpeed - 1) then
                speedCount <= 0;
                move_En <= ACTIVE;

            else
                speedCount <= speedCount + 1;
            end if;

        end if;
    end process;

    -----------------------------TIMER_CLEAR--
   timerClear <= ACTIVE when
        (currentState = SERVE_LEFT) or
        (currentState = SERVE_RIGHT) or
        (currentState = WAIT_LEFT_HIT) or
        (currentState = WAIT_RIGHT_HIT) or
        (currentState = GAME_OVER)
    else not ACTIVE;
    
    ------------------------HIT_TIMER--
    HIT_TIMER: process(clock, reset)
    begin
        if (reset = ACTIVE) then
            hitCount <= 0;

        elsif rising_edge(clock) then

            if (currentState = WAIT_LEFT_HIT) or
               (currentState = WAIT_RIGHT_HIT) then

                if (hitCount < HIT_COUNT-1) then
                    hitCount <= hitCount + 1;
                end if;

            else
                hitCount <= 0;
            end if;

        end if;
    end process;

    hitExpired <= ACTIVE when
        (hitCount = HIT_COUNT-1)
    else not ACTIVE;

    ---------------------------BALL_POSITION--
    BALL_POSITION: process(clock, reset)
    begin
        if (reset = ACTIVE) then
            ballPosition <= 15;

        elsif rising_edge(clock) then

            case currentState is

                -------------------SERVE_LEFT--
                when SERVE_LEFT =>
                    ballPosition <= 15;

                ------------------SERVE_RIGHT--
                when SERVE_RIGHT =>
                    ballPosition <= 0;

                -------------------MOVE_RIGHT--
                when MOVE_RIGHT =>

                    -- Return ball to next server
                    if (nextState = SERVE_LEFT) then
                        ballPosition <= 15;

                    elsif (nextState = SERVE_RIGHT) then
                        ballPosition <= 0;

                    -- Move ball toward LED0
                    elsif (move_En = ACTIVE) and
                          (nextState = MOVE_RIGHT) then

                        if (ballPosition > 0) then
                            ballPosition <= ballPosition - 1;
                        end if;
                    end if;

                --------------------MOVE_LEFT--
                when MOVE_LEFT =>

                    -- Return ball to next server
                    if (nextState = SERVE_LEFT) then
                        ballPosition <= 15;

                    elsif (nextState = SERVE_RIGHT) then
                        ballPosition <= 0;

                    -- Move ball toward LED15
                    elsif (move_En = ACTIVE) and
                          (nextState = MOVE_LEFT) then

                        if (ballPosition < 15) then
                            ballPosition <= ballPosition + 1;
                        end if;
                    end if;

                ----------------WAIT_RIGHT_HIT--
                when WAIT_RIGHT_HIT =>

                    -- Successful bounce toward left
                    if (nextState = MOVE_LEFT) then
                        ballPosition <= 0;

                    elsif (nextState = SERVE_RIGHT) then
                        ballPosition <= 0;

                    elsif (nextState = SERVE_LEFT) then
                        ballPosition <= 15;
                    end if;

                -----------------WAIT_LEFT_HIT--
                when WAIT_LEFT_HIT =>

                    -- Successful bounce toward right
                    if (nextState = MOVE_RIGHT) then
                        ballPosition <= 15;

                    elsif (nextState = SERVE_LEFT) then
                        ballPosition <= 15;

                    elsif (nextState = SERVE_RIGHT) then
                        ballPosition <= 0;
                    end if;

                ---------------------GAME_OVER--
                when GAME_OVER =>
                    null;

            end case;
        end if;
    end process;

    ----------------------------UPDATE_SCORE--
    PLAYER_RIGHT_MISS: process(reset, clock)
    begin
        if (reset = ACTIVE) then
            rightScore <= 0;

        elsif rising_edge(clock) then

            -- Right player earns a point
            if (rightScoreEn = ACTIVE) then

                if (rightScore < 99) then
                    rightScore <= rightScore + 1;
                end if;
            end if;
        end if;
    end process;

    PLAYER_LEFT_MISS: process(reset, clock)
    begin
        if (reset = ACTIVE) then
            leftScore <= 0;

        elsif rising_edge(clock) then

            -- Left player earns a point
            if (leftScoreEn = ACTIVE) then

                if (leftScore < 99) then
                    leftScore <= leftScore + 1;
                end if;
            end if;
        end if;
    end process;

   -------------------------ALTERNATE_SERVE--
    ALTERNATE_SERVE: process(reset, clock)
    begin
        if (reset = ACTIVE) then
            -- Left serves first, right serves second
            serveTurn <= '0';

        elsif rising_edge(clock) then

            if (leftScoreEn = ACTIVE) or
               (rightScoreEn = ACTIVE) then

                serveTurn <= not serveTurn;
            end if;

        end if;
    end process;
    
    -----------------------------WINNER_REG--
    WINNER_REG: process(reset, clock)
     begin
        if (reset = ACTIVE) then
            winner <= '0';

        elsif rising_edge(clock) then

            if (nextState = GAME_OVER) then

                if (leftScoreEn = ACTIVE) then
                    winner <= '1';

                elsif (rightScoreEn = ACTIVE) then
                    winner <= '0';
                end if;

            end if;
        end if;
    end process;

    -------------------------------DRIVE_LED--
    DRIVE_LED: process(ballPosition, currentState, winner)
        variable tempLED: STD_LOGIC_VECTOR(15 downto 0);
    begin
        tempLED := (others => not ACTIVE);

        case currentState is

            -----------------------GAME_OVER--
            when GAME_OVER =>

                if (winner = ACTIVE) then
                    tempLED(15 downto 12) := "1111";

                else
                    tempLED(3 downto 0) := "1111";
                end if;


           ----------WAIT_RIGHT_HIT--
            when WAIT_RIGHT_HIT =>
                tempLED(0) := ACTIVE;


            -------WAIT_LEFT_HIT--
            when WAIT_LEFT_HIT =>
                tempLED(15) := ACTIVE;


           -----------OTHERS--
            when others =>
                tempLED(ballPosition) := ACTIVE;

        end case;

        led <= tempLED;
    end process;

    ----------------------------SCORE_OUTPUT--
    score_P_Left <=
        std_logic_vector(to_unsigned(leftScore / 10, 4)) &
        std_logic_vector(to_unsigned(leftScore mod 10, 4));

    score_P_Right <=
        std_logic_vector(to_unsigned(rightScore / 10, 4)) &
        std_logic_vector(to_unsigned(rightScore mod 10, 4));

    -----------------------------GAME_OUTPUT--
    gameOver <= ACTIVE when
        (currentState = GAME_OVER)
    else not ACTIVE;

end LED_PONG_ARCH;
