# Immersive Pong Arcade Game

**Jonah Stein, Aiden Suganuma**  
**ECE 350: Digital Systems**

## Project Description

The goal of this project was to create a working and upgraded rendition
of the classic arcade game Pong, running on a custom MIPS-based
processor designed and implemented in Verilog. All game logic - ball
physics, paddle collision, scoring, and audio timing - is written in
assembly and executes on that processor. Supporting Verilog modules
handle VGA timing, sprite rendering, PWM audio, and memory-mapped I/O,
providing the hardware interface between the processor and the FPGA
peripherals.

Additionally, we sought to deliver a more immersive experience by
building an enclosure for the arcade machine and including hardware
elements designed to further engage the players beyond the game itself.

## Design and Specifications

Our Pong game machine is housed within a wooden casing in which the
following parts live:

### Core components:

- Digilent Nexys A7-100T

- LCD Monitor

- 4x buttons

### Immersive elements:

- Motor

- 2x push-pull solenoids

- Speaker

**Electrical Details:**

- 2x NMOS transistors

- 2x 9V batteries

## I/O

Inputs:

- 4x buttons for controlling the paddle positions

Output:

- LCD Monitor to display the game

- Motor with a wheel on it that starts spinning as the game nears a
  close

- 2x solenoids that toggle on ball collision

- Speaker to output notes corresponding to collisions, points, and game
  ending

## Processor Modifications

To complete this project, 3 custom instructions were implemented, each
with their own intricacies.

**Bit Test (btst):**

This is an R-type instruction that writes {31’b0, rs\[shamt\]} into rd.
The button inputs are stored as individual bits within a larger 32-bit
button register. Each bit in that register maps to a separate button
(i.e. paddle1 up in bit 0). In the assembly code, we need to know the
current states of these individual buttons, but this is difficult
because we aren’t currently able to index into the bits in a register.
This instruction simplifies the solution.

btst \$rd, \$rs, shamt

Implementation: Bit test takes advantage of the ALU’s right shift
functionality. When the ALU receives bit test’s alu_opcode, it outputs
the result of the right barrel shifter. Additionally, the assembler was
updated to properly encode a shift amount into the machine instruction.

**Absolute Difference (absdif):**

Absdif is an R-type instruction that returns the absolute value of
\$rs - \$rt. After a collision with a paddle, the ball’s speed is
updated partially according to the ball’s distance from the center of
the paddle. This instruction replaces the need for a few repetitive
assembly lines in the game program.

absdif \$rd, \$rs, \$rt

Implementation: A second full adder module was added to the execute
stage. This adder is responsible for subtracting \$rs from \$rt, while
the ALU subtracts \$rt from \$rs. The output is then chosen to be the
result that is positive. If the result is zero, then the chosen result
doesn’t matter.

**Clamp (clamp):**

An I-type instruction that works according to the following logic:

if \$rs \< 0 : \$rd \<= 0; if \$rs \> immed: \$rd \<= immed;else \$rd
\<= \$rs

The purpose of this instruction is to validate that the paddles and
balls are staying within the bounds of the screen. This instruction
could’ve been implemented as an R-type instruction; however, that
would’ve required either extra assembly lines to calculate the bounds
each time, or storing the bounds in memory during the start and
continuously refetching when needed. This design requires that the bound
be specified in the assembly code itself, which was subjectively
preferred in this case. It should be noted that the immediate’s value
must be positive.

clamp \$rd, \$rs, N

Implementation: Clamp uses the same adder module introduced to implement
the absolute difference instruction. The ALU could’ve been used, but
that would’ve required editing much of the logic that goes into choosing
the ALU inputs. Then the sign of \$rs and the sign of the output of the
adder module are used to determine the output.

**General Updates:**

Implementing these instructions required editing the mux that chose the
input to the O register in the X/M pipeline stage. The previous
implementation had a 4-way mux that chose between 3 options, but there
are now 6 options to choose between.

## Memory Mapped I/O

The hardware outputs, button inputs, and screen objects are all
controlled by the processor via new architectural registers that map to
memory addresses. Below is a table of the memory mappings implemented:

| Name        | Address | Description                                                            |
| ----------- | ------- | ---------------------------------------------------------------------- |
| button_data | 4096    | \[0\]=Paddle1Down, \[1\]=Paddle1Up \[2\]=Paddle2Down), \[3\]=Paddle2Up |
| paddle1     | 4097    | Position of the top of paddle1                                         |
| paddle2     | 4098    | Position of the top of paddle2                                         |
| ballX       | 4099    | X coordinate of top left corner of ball                                |
| ballY       | 5000    | Y coordinate of top left corner of ball                                |
| score1      | 5001    | Player 1’s score                                                       |
| score2      | 5002    | Player 2’s score                                                       |
| gamePlaying | 5003    | \[0\] = 0 means game over. \[0\]=1 means game is currently playing     |
| frameReady  | 5004    | \[0\] = 1 indicates screen object positions can update                 |
| audioWrite  | 5005    | Determines note to play from a .mem file                               |
| outputSols  | 5006    | \[0\] = 1 activates the solenoids                                      |
| outputMot   | 5007    | \[0\] = 1 Starts the motor                                             |

## Circuit Designs

The circuits to drive the solenoids and motor were made so that the FPGA
could easily trigger their respective control devices with its GPIO
pins. The NMOS transistor allows the low-current FPGA control signal to
switch a much higher-current path from the external power source to the
actuator. In this setup, the GPIO pin drives the transistor’s gate, and
when the gate is driven high, the transistor turns on and completes the
circuit through the solenoid or motor. This lets the external supply
power the device without forcing the FPGA to source that current
directly. A resistor is included to control the gate signal, and the
shared ground ensures the FPGA and power circuit use the same voltage
reference.

### **Solenoid Circuit:**

<img src="media/image1.png" style="width:6.32813in;height:2.91751in" />

### Motor Circuit:

<img src="media/image2.png" style="width:5.85774in;height:3.28481in" />

### FPGA connections

<img src = "media/image3.png" style="width:5.85774in;height:4.78in"/>

## Test Plans

All of the custom instructions were tested with short assembly scripts
designed to trigger each of their respective edge cases. A validation
document was created for each custom instruction to validate its
behavior. The assembler was used to create memory files for each of
these, which were then added to the test_files directory for the
autotester to use. In addition to making sure these new tests passed, we
made sure that all of the previous test files also passed, to ensure
that nothing had broken during implementation of the new instructions.

We tested the buttons individually at first to make sure the debouncing
logic ran properly and that the GPIO pins were receiving the proper
signals. To aid in this testing, we temporarily hooked up lights on the
board to the button outputs to validate whether the hardware was working
as expected

The solenoids and motor were first tested with an external power source
to confirm that the circuit was properly configured before receiving
input from the FPGA. Then, we used a multimeter to examine whether its
ports were high or not to compare that against what we were actually
observing.

Loading everything onto the FPGA as a unit required a lot of testing
involving examining the schematics that would be generated during
synthesis, and then making educated guesses on what to update to
potentially fix the issue.

Testing the game itself just required lots of gameplay. At first, both
the paddles and the ball were too slow, which made the game long and
boring. There were also a few issues with collision smoothness and
scoring logic. Over time, the parameters were tuned to what they are
now.

## Assembly Code Overview:

Our code first initializes all the initial positions of the objects and
the game states. That includes setting the paddles to be at the
mid-height position, the ball to be at the center of the screen, and
both scores to be 0.

Then, the game loop begins. The ball always goes towards player 2 at the
very start of the game. Each paddle’s position is then updated by
reading the values of the button inputs (using the ‘btst’ instruction)
corresponding to its movement. Before the position is finalized, the
custom ‘clamp’ instruction ensures that the entirety of each paddle
stays on the screen. Finally, each paddle’s position is written to its
MMIO register to update the screen.

After the paddle positions have been updated, the ball’s X and Y
coordinates are updated using dX and dY values stored in designated
registers. The code goes on to check for collisions between walls and
the paddles. If the ball hits the top or the bottom of the screen, dY
just flips. If the ball hits the sides, then one of the players wins a
point.

When colliding with a paddle, the ball’s X velocity is negated, and its
Y velocity is determined by the ball’s distance from the center of the
paddle. This value is calculated using the custom ‘absdif’ instruction.
Once the ball’s movement has been updated, it’s new X and Y coordinates
are clamped and written to their respective MMIO registers.

Before jumping back to the beginning of the loop, the code continuously
waits to receive a signal from the VGA controller indicating that the
entire screen has been updated. Once back at the start of the game_loop,
if any of the scores are greater than 9, then that player is the winner,
and the end sequence is triggered.

The end sequence, along with other smaller events throughout the
gameplay, leverages the rest of the output modules onboard the arcade
machine by interfacing with them through MMIO, the same way the code did
with paddle and ball positions.

## Challenges Encountered:

### Vivado Synthesis Optimized Away Components:

When the VGA was first tested with its Verilog modules, the paddles and
ball were properly showing up, but the player’s scores were absent. The
scores were designed to be displayed with RAM modules loaded with
sprites of the digits, in a similar fashion to how they were in Lab 8.
Each player’s score was assigned a single RAM module, which was
responsible for filling a designated 50x50 pixel box on the screen.

We first confirmed that the positions of the scores were being allocated
properly and that the memory file was correctly loading into the RAMs.
While checking the logs during synthesis, we realized that Vivado was
removing both of the RAMs for the scores. After checking the schematic,
it turned out that the CPU itself was also being optimized away.

To prevent the CPU from being synthesized away, we gave it random LED
outputs to the FPGA. However, it was difficult for us to do the same for
the RAMs. After hours of debugging, we decided to pivot our approach to
displaying the digits on the screen.

Since there are only 10 digits, we decided that we could hardcode each
of them in the VGA controller. We also ended up hardcoding the designs
of ‘W’, ‘I’, and ‘N’, for display on the end screen.

### Screen Timing Updates

When we first loaded the assembly instructions into memory, and
programmed the FPGA, everything was moving uncombrehensibly quick. The
ball appeared to be moving in 10 places at once, and any click of a
button to control the paddles would instantly move them to the very top
or bottom of the screen. This was a result of the assembly instructions
running out of sync with the screen’s refresh rate.

To fix this, we added another memory-mapped register to store whether
the screen had finished being set. Then, in our assembly file, we
continued reading from that register until the signal turned on, at
which point the code loops again to update every object’s position.

**Pulldown resistor button**

When we first transitioned to using buttons via the GPIO pins instead of
the ones native to the FPGA, we were receiving constant high signals
from each one, despite the buttons being unpressed. It turned out that
we needed to have a pulldown resistor at the GPIO port, as all the
inputs were rounding up to be high. This took us a while to diagnose,
and we only did so after adding a resistor to the pin and witnessing the
expected outputs. We ended up fixing this by declaring the GPIO pins to
use their embedded pulldown resistors in the constraints file.

## Future Improvements

- Better wire management and more organized housing

- More forms of outputs on the actual game dashboard, including LEDs or
  heat elements

- Tunable game parameters via machine inputs (as opposed to changing the
  assembly code)

- Increasing ball velocity

## Pictures:

<img src="media/image5.png"
style="width:4.71875in;height:5.24306in" />

<img src="media/image4.png"
style="width:4.55859in;height:6.07813in" />
