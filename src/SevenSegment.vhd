----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- Design Name: Stevie Noel
-- Module Name: SevenSegment - Behavioral 
-- Tool Versions: 
-- Description: Controls the four-digit seven-segment display on the Basys3.
-- Uses multiplexing to display the scores of both players.
-- The left two digits display the left player's score.
-- The right two digits display the right player's score.
-- Leading zeros are blanked for scores below ten.
-- When the game ends, the display flashes a victory pattern.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SEVEN_SEGMENT is
    Port (
        reset:    in STD_LOGIC;
        clock:    in STD_LOGIC;

        digit3:   in STD_LOGIC_VECTOR(3 downto 0);
        digit2:   in STD_LOGIC_VECTOR(3 downto 0);
        digit1:   in STD_LOGIC_VECTOR(3 downto 0);
        digit0:   in STD_LOGIC_VECTOR(3 downto 0);

        blank3:   in STD_LOGIC;
        blank2:   in STD_LOGIC;
        blank1:   in STD_LOGIC;
        blank0:   in STD_LOGIC;

        gameOver: in STD_LOGIC;
        sevenSegs: out STD_LOGIC_VECTOR(6 downto 0);
        anodes:    out STD_LOGIC_VECTOR(3 downto 0)
    );
end SEVEN_SEGMENT;

architecture SEVEN_SEGMENT_ARCH of SEVEN_SEGMENT is
     -----------------------------CONSTANTS--
    constant ACTIVE: STD_LOGIC := '1';

    -- 100 MHz clock, flash every 0.5 seconds
    constant FLASH_COUNT: positive := 50000000;

    -------------------------------SIGNALS--
    signal refreshCount: unsigned(16 downto 0) := (others => '0');
    signal digitSelect: STD_LOGIC_VECTOR(1 downto 0);

    signal selectedDigit: STD_LOGIC_VECTOR(3 downto 0);
    signal selectedBlank: STD_LOGIC;

    signal flashCount: integer range 0 to FLASH_COUNT-1 := 0;
    signal flashOn: STD_LOGIC;
    
begin

    --------REFRESH_TIMER--
    REFRESH_TIMER: process(clock, reset)
    begin
        if (reset = ACTIVE) then
            refreshCount <= (others => '0');

        elsif rising_edge(clock) then
            refreshCount <= refreshCount + 1;
        end if;
    end process;

    digitSelect <= std_logic_vector(refreshCount(16 downto 15));                
    
    ----------------------------FLASH_TIMER--
    FLASH_TIMER: process(clock, reset)
    begin
        if (reset = ACTIVE) then
            flashCount <= 0;
            flashOn <= ACTIVE;

        elsif rising_edge(clock) then

            if (gameOver = ACTIVE) then

                if (flashCount = FLASH_COUNT-1) then
                    flashCount <= 0;
                    flashOn <= not flashOn;

                else
                    flashCount <= flashCount + 1;
                end if;

            else
                flashCount <= 0;
                flashOn <= ACTIVE;
            end if;

        end if;
    end process;
     
    ------SELECT_DIGIT--
    SELECT_DIGIT: process(digitSelect, digit3, digit2,
                          digit1, digit0, blank3, blank2,
                          blank1, blank0)
    begin
        selectedDigit <= "0000";
        selectedBlank <= '0';
        anodes <= "1111";

        case digitSelect is

            -----------------------LEFTMOST--
            when "00" =>
                anodes <= "0111";
                selectedDigit <= digit3;
                selectedBlank <= blank3;

            -------------------SECOND_LEFT--
            when "01" =>
                anodes <= "1011";
                selectedDigit <= digit2;
                selectedBlank <= blank2;

            -------------------THIRD_LEFT--
            when "10" =>
                anodes <= "1101";
                selectedDigit <= digit1;
                selectedBlank <= blank1;

            ----------------------RIGHTMOST--
            when others =>
                anodes <= "1110";
                selectedDigit <= digit0;
                selectedBlank <= blank0;

        end case;
    end process;
    
    ----------------------------DRIVE_SEGMENT--
    DRIVE_SEGMENT: process(selectedDigit, selectedBlank,
                           gameOver, flashOn, digitSelect)
    begin
        sevenSegs <= "1111111";

        if (gameOver = ACTIVE) then

            if (flashOn = ACTIVE) then

                case digitSelect is

                    when "00" =>
                        sevenSegs <= "0010001"; -- y

                    when "01" =>
                        sevenSegs <= "0001000"; -- A

                    when "10" =>
                        sevenSegs <= "0010001"; -- y

                    when others =>
                        sevenSegs <= "0010001"; -- y

                end case;

            else
                sevenSegs <= "1111111";
            end if;

        elsif (selectedBlank = ACTIVE) then
            sevenSegs <= "1111111";

        else

            case selectedDigit is

                when "0000" => sevenSegs <= "1000000"; -- 0
                when "0001" => sevenSegs <= "1111001"; -- 1
                when "0010" => sevenSegs <= "0100100"; -- 2
                when "0011" => sevenSegs <= "0110000"; -- 3
                when "0100" => sevenSegs <= "0011001"; -- 4
                when "0101" => sevenSegs <= "0010010"; -- 5
                when "0110" => sevenSegs <= "0000010"; -- 6
                when "0111" => sevenSegs <= "1111000"; -- 7
                when "1000" => sevenSegs <= "0000000"; -- 8
                when "1001" => sevenSegs <= "0010000"; -- 9

                when others => sevenSegs <= "1111111";

            end case;

        end if;
    end process;
    
end SEVEN_SEGMENT_ARCH;
