# $s6 = score1, $s7=score2, $s5=balldX, $s4=balldY, $s3=audio_timer
initialize_game:
# Initializing game conditions
addi $t0, $0, 220
addi $s6, $0, 0
addi $s7, $0, 0
addi $s3, $0, 0

sw $t0, 4097($0) # paddle1
sw $t0, 4098($0) # paddle2
sw $0, 5001($0) # score1
sw $0, 5002($0) # score2
sw $0, 5005($0) # audio off
addi $t0, $0, 1
sw $t0, 5003($0) # gamePlaying = 1

addi $t9, $0, 0

# Game loop (while score 1 < 9 and score 2 < 9)
start_point:
# Reset ball position
addi $t1, $0, 315
addi $t2, $0, 235
sw $t1, 4099($0) # ballX
sw $t2, 5000($0) # ballY

# If scores are greater than or equal to 9 (the threshold), go to end
addi $t0, $0, 9
blt $t0, $s6, end_game_sequence
blt $t0, $s7, end_game_sequence

addi $s4, $0, 0 # No Y velocity initially (can change this later)
# Going to start the ball going towards the player who won the point each time (stored in $t9)
# $t9 = 1 => player 2 wins, send ball with negative xvelocity
addi $s5, $0, -3
bne $t9, $0, game_loop
sub $s5, $0, $s5


## Normal game logic
game_loop:

## Audio timer: decrement $s3 each frame; silence when it reaches 0
blt $0, $s3, audio_tick
j audio_tick_done
audio_tick:
addi $s3, $s3, -1
bne $s3, $0, audio_tick_done
sw $0, 5005($0)   # timer expired; silence speaker
audio_tick_done:

lw $s0, 4096($0) # Load button presses

# Check player 1 movement
btst $t0, $s0, 1 # Paddle1 up
btst $t1, $s0, 0 # Paddle1 down
sub $t3, $t1, $t0 # down - up: pressing up decreases Y (moves up on screen)
lw $t0, 4097($0) # Get paddle 1's position
add $t0, $t0, $t3 # calculate new padddle1 position
addi $t1, $0, 1
bne $t0, $t1, check_next_p1move_update
addi $t0, $0, 6
j update_paddle1_pos

check_next_p1move_update:
addi $t1, $0, -1
bne $t0, $t1, update_paddle1_pos
addi $t0, $0, -6

update_paddle1_pos:
clamp $t0, $t0, 440 # Make sure paddle stays in bounds
sw $t0, 4097($0) # save paddle1 position

# Check player 2 movement
btst $t0, $s0, 3 # Paddle2 up
btst $t1, $s0, 2 # Paddle2 down
sub $t3, $t1, $t0 # down - up: pressing up decreases Y (moves up on screen)
lw $t0, 4098($0) # Get paddle 1's position
add $t0, $t0, $t3 # calculate new padddle1 position

addi $t1, $0, 1
bne $t0, $t1, check_next_p2move_update
addi $t0, $0, 6
j update_paddle2_pos

check_next_p2move_update:
addi $t1, $0, -1
bne $t0, $t1, update_paddle2_pos
addi $t0, $0, -6

update_paddle2_pos:
clamp $t0, $t0, 440 # Make sure paddle stays in bounds
sw $t0, 4098($0) # save paddle 2 position


## Check ball movement
# Step 1: Update ball position and store in s0, s1
lw $s0, 4099($0) # Starting with xposition
add $s0, $s0, $s5

lw $s1, 5000($0) # yposition
add $s1, $s1, $s4


# Update movement
# Step 2: Check collission with side walls (point scored)
blt $s0, $0, p2point # This might not work, because s0 will never be less than 0
# Scratch that, should work, might just take an extra turn
addi $t0, $0, 630
blt $t0, $s0, p1point

# Step 3: Check collisions with top and bottom walls (flip vertical velocity)
blt $s1, $0, flip_ball_y_velocity
addi $t0,$0, 470
blt $t0, $s1, flip_ball_y_velocity


# Step 4: Check collisions with paddles (flip horizontal velocity + do something with absdif
check_collisions:
# Check paddle 1 collisions

# First need to check if ball is in column of paddle
addi $t0, $0, 40
blt $t0, $s0, check_paddle2 # If 40 < ballX, then not going to be colliding
addi $t0, $0, 30
blt $s0, $t0, finalize_ball_update # If ballX < 30, then just continue playing game
blt $0, $s5, finalize_ball_update # Checks whether horizontal velocity has already flipped

# Then need to check whether y's align
lw $s2, 4097($0)
addi $t0, $s2, -9 # top of paddle that top of ball can hit
blt $s1, $t0, finalize_ball_update # Ball above paddle
addi $t0, $s2, 40 # bottom of paddle
blt $t0, $s1, finalize_ball_update # If t0 < s1, then ball is below paddle
# If we're here, then ball is in contact with paddle and hasn't bounced yet
j collision_paddle1


check_paddle2:
# First need to check if ball is in column of paddle
addi $t0, $0, 590
blt $s0, $t0, finalize_ball_update # If ballX < 630, then not going to be colliding
addi $t0, $0, 600
blt $t0, $s0, finalize_ball_update # If 610 < ballX, then just continue playing game
blt $s5, $0, finalize_ball_update # Checks whether horizontal velocity has already flipped

# Then need to check whether y's align
lw $s2, 4098($0)
addi $t0, $s2, -9 # top of paddle that top of ball can hit
blt $s1, $t0, finalize_ball_update # Ball above paddle
addi $t0, $s2, 40 # bottom of paddle
blt $t0, $s1, finalize_ball_update # If t0 < s1, then ball is below paddle
# If we're here, then ball is in contact with paddle and hasn't bounced yet
j collision_paddle2


# Save the ball positions (placed after everything that way we can compute changes to velocity properly
finalize_ball_update:
clamp $s1, $s1, 470
sw $s1, 5000($0)
clamp $s0, $s0, 630
sw $s0, 4099($0)

# Sync to VGA refresh: spin until frame_ready (addr 5004) is set, then clear it
wait_vsync:
lw $t0, 5004($0)
blt $0, $t0, vsync_ready
j wait_vsync
vsync_ready:
addi $t0, $0, 1
sw $t0, 5004($0)   # write-to-clear frame_ready
j game_loop


p1point:
addi $t9, $0, 0 # Used to determine which direction ball goes
addi $s6, $s6, 1
sw $s6, 5001($0)
addi $t0, $0, 30    # note 14 = C6 (1046 Hz), enable=1 — score sound
sw $t0, 5005($0)
addi $s3, $0, 5     # hold for 5 frames
addi $t0, $0, 6
blt $t0, $s6, score_above_6  # if 6 < score1, turn motor on
j start_point

p2point:
addi $t9, $0, 1
addi $s7, $s7, 1
sw $s7, 5002($0)
addi $t0, $0, 30    # note 14 = C6 (1046 Hz), enable=1 — score sound
sw $t0, 5005($0)
addi $s3, $0, 5     # hold for 5 frames
addi $t0, $0, 6
blt $t0, $s7, score_above_6  # if 6 < score2, turn motor on
j start_point

score_above_6:
addi $t0, $0, 1
sw $t0, 5007($0)
j start_point

flip_ball_y_velocity:
sub $s4, $0, $s4
addi $t0, $0, 19    # note 3 = F4 (349 Hz), enable=1 — wall bounce
sw $t0, 5005($0)
addi $s3, $0, 3     # hold for 3 frames
lw $t0, 5006($0)
addi $t1, $0, 1
sub $t0, $t1, $t0   # flip: 0->1, 1->0
sw $t0, 5006($0)
j check_collisions

collision_paddle1:
# Flip x velocity
sub $s5, $0, $s5
addi $t0, $0, 23    # note 7 = C5 (523 Hz), enable=1 — paddle hit
sw $t0, 5005($0)
addi $s3, $0, 3     # hold for 3 frames
lw $t0, 5006($0)
addi $t1, $0, 1
sub $t0, $t1, $t0   # flip: 0->1, 1->0
sw $t0, 5006($0)

# Find the difference from the center of the paddle
lw $t0, 4097($0)
addi $t0, $t0, 20 # Loading center of paddle into $t0

lw $t1, 5000($0)
addi $t1, $t1, 5 # Loading center of ball

sub $t5, $t0, $t1

absdif $t2, $t1, $t0 # t2 stores ball's distance from center of paddle

addi $t3, $0, 3
addi $t4, $0, 0
blt $t2, $t3, update_bvp1
addi $t4, $0, 1
addi $t3, $0, 8
blt $t2, $t3, update_bvp1
addi $t4, $0, 2
addi $t3, $0, 15
blt $t2, $t3, update_bvp1
addi $t4, $0, 3

update_bvp1:
add $s4, $0, $t4
blt $t5, $0, finalize_ball_update
sub $s4, $0, $s4 # otherwise flip the velocity
j finalize_ball_update


# Might be able to condense this logic into the top one
collision_paddle2:
# Flip x velocity
sub $s5, $0, $s5
addi $t0, $0, 23    # note 7 = C5 (523 Hz), enable=1 — paddle hit
sw $t0, 5005($0)
addi $s3, $0, 3     # hold for 3 frames
lw $t0, 5006($0)
addi $t1, $0, 1
sub $t0, $t1, $t0   # flip: 0->1, 1->0
sw $t0, 5006($0)

# Find the difference from the center of the paddle
lw $t0, 4098($0)
addi $t0, $t0, 20 # Loading center of paddle into $t0

lw $t1, 5000($0)
addi $t1, $t1, 5 # Loading center of ball

sub $t5, $t0, $t1

absdif $t2, $t1, $t0 # t2 stores ball's distance from center of paddle

addi $t3, $0, 3
addi $t4, $0, 0
blt $t2, $t3, update_bvp2
addi $t4, $0, 1
addi $t3, $0, 8
blt $t2, $t3, update_bvp2
addi $t4, $0, 2
addi $t3, $0, 15
blt $t2, $t3, update_bvp2
addi $t4, $0, 3

update_bvp2:
add $s4, $0, $t4
blt $t5, $0, finalize_ball_update
sub $s4, $0, $s4 # otherwise flip the velocity
j finalize_ball_update

end_game_sequence:
sw $0, 5003($0)   # gamePlaying = 0: freeze display on end screen
sw $0, 5007($0)   # outputMot[0] off

addi $t0, $0, 23
sw $t0, 5005($0)   # note 7, enable=1
addi $s3, $0, 3
ega_note1:
lw $t0, 5004($0)
blt $0, $t0, ega_note1_vsync
j ega_note1
ega_note1_vsync:
sw $t0, 5004($0)   # clear frame_ready
addi $s3, $s3, -1
bne $s3, $0, ega_note1

addi $t0, $0, 25
sw $t0, 5005($0)   # note 9, enable=1
addi $s3, $0, 3
ega_note2:
lw $t0, 5004($0)
blt $0, $t0, ega_note2_vsync
j ega_note2
ega_note2_vsync:
sw $t0, 5004($0)
addi $s3, $s3, -1
bne $s3, $0, ega_note2

addi $t0, $0, 27
sw $t0, 5005($0)   # note 11, enable=1
addi $s3, $0, 3
ega_note3:
lw $t0, 5004($0)
blt $0, $t0, ega_note3_vsync
j ega_note3
ega_note3_vsync:
sw $t0, 5004($0)
addi $s3, $s3, -1
bne $s3, $0, ega_note3

addi $t0, $0, 29
sw $t0, 5005($0)   # note 13, enable=1
addi $s3, $0, 3
ega_note4:
lw $t0, 5004($0)
blt $0, $t0, ega_note4_vsync
j ega_note4
ega_note4_vsync:
sw $t0, 5004($0)
addi $s3, $s3, -1
bne $s3, $0, ega_note4

sw $0, 5005($0)   # silence audio

wait_for_restart:
lw $t0, 4096($0)
bne $t0, $0, initialize_game
j wait_for_restart