
# FPGA Ping Pong

An interactive two-player Ping Pong game implemented in VHDL
on the Digilent Basys 3 FPGA.

## Project Overview

This project demonstrates digital logic design, finite state
machines, timing control, and hardware-software integration
through an interactive FPGA-based game.

## Features

- Two-player gameplay
- 16-LED playing field
- Alternating serves
- Player reaction timing
- Adjustable game speed
- Configurable winning score up to 99
- Win-by-two scoring rule
- Seven-segment score display
- Game reset functionality

## Hardware

- Digilent Basys 3 FPGA
- Onboard LEDs
- Push buttons
- Slide switches
- Seven-segment display

## Languages & Tools

- VHDL
- AMD Xilinx Vivado
- Vivado Simulator
- Xilinx Design Constraints (XDC)

## System Architecture

The system uses a finite state machine to manage gameplay,
ball movement, player responses, scoring, and game completion.

## Repository Structure

| File | Description |
|---|---|
| src/LED_PONG.vhd | Main game logic |
| src/LED_PONG_BASYS3.vhd | Hardware wrapper |
| src/SevenSegment.vhd | Seven-segment display driver |
| testbench/LED_PONG_TB.vhd | Simulation testbench |
| constraints/Config.xdc | Hardware pin assignments |

## Verification

A VHDL testbench supports simulation and verification
of the game logic before hardware implementation.

## Engineering Skills

- RTL design
- Finite state machine implementation
- Sequential and combinational logic
- Clock-based timing control
- Hardware constraints
- Functional simulation
- FPGA implementation

## Author

Stevie A. Noel

Computer Engineering | Kennesaw State University

[LinkedIn](https://www.linkedin.com/in/stevie-noel/)
