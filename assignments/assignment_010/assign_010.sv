// DAV Assignment 010: Sequential Logic
// Latch = level-sensitive (follows d while enabled). Flip-flop = edge-triggered (samples d only on a clock edge).
// always_latch -> latch, always_ff -> flip-flops, always_comb -> gates (no memory)
// Use <= (non-blocking) in always_ff / always_latch, = (blocking) in always_comb


// ---- Problem 1a: D latch ----
module d_latch (
    input logic d,                  // data in
    input logic en,                 // enable: 1 = transparent, 0 = hold
    output logic q                  // stored value
);
    always_latch begin              // latch block; leaving out the else is what creates memory
        if (en == 1) begin
            q <= d;                 // en = 1 -> q follows d
        end                         // en = 0 -> no assignment, so q keeps its old value
    end
endmodule


// ---- Problem 1f: negative-edge D flip-flop from two D latches ----
// Master and slave are never open at the same time, so d can't pass straight to q.
// clk = 1: master open (tracks d), slave closed (q holds)
// clk 1->0: master freezes d, slave opens and passes it to q  -> q only changes on the falling edge
// (swap clk / ~clk to get the positive-edge version from lecture)
module d_ff_from_latches (
    input  logic d,
    input  logic clk,
    output logic q
);
    logic master_q;                 // internal wire between the two latches (not a port)

    // named ports: .<d_latch port> (<signal in this module>)
    d_latch master (
        .d  (d),                    // master takes the outside d
        .en (clk),                  // open while clk = 1
        .q  (master_q)              // output feeds the slave
    );

    d_latch slave (
        .d  (master_q),             // slave takes the master's held value
        .en (~clk),                 // open while clk = 0 (~ = NOT)
        .q  (q)                     // final output
    );
endmodule


// ---- Problem 1b: D flip-flop ----
module d_ff(
    input logic d,
    input logic clk,
    output logic q
);
    always_ff @(posedge clk) begin  // wakes up only on the rising edge of clk
        q <= d;                     // sample d at the edge, hold until the next edge
    end
endmodule


// ---- Problem 1c: 8-bit register ----
// 8 D flip-flops side by side (parallel, not chained), all sharing one clock
module register8(
    input logic [7:0] d,            // 8-bit bus in, one bit per flip-flop
    input logic clk,                // shared clock -> all 8 bits captured at the same instant
    output logic [7:0] q
);
    always_ff @(posedge clk) begin
        q <= d;                     // same as d_ff, just 8 bits wide
    end
endmodule


// ---- Problem 1d: 8-bit register with synchronous reset ----
// Synchronous = reset only takes effect at a clock edge
module sync_rst_register8(
    input logic [7:0] d,
    input logic clk,
    input logic rst,                // active-high reset
    output logic [7:0] q
);
    always_ff @(posedge clk) begin  // only clk in the list -> reset waits for the edge
        if (rst) begin              // reset checked first = highest priority
            q <= '0;                // '0 fills every bit with 0
        end else begin
            q <= d;                 // normal load
        end
    end
endmodule


// ---- Problem 1e: 8-bit register, async active-low reset + enable ----
// Asynchronous = reset happens immediately, without waiting for clk
// Priority: reset > enable > hold
module async_rst_neg_register8(
    input logic [7:0] d,
    input logic clk,
    input logic en,                 // 1 = load d, 0 = hold
    input logic rst_n,              // _n = active-low: resets when 0
    output logic [7:0] q
);
    always_ff @(posedge clk or negedge rst_n) begin     // rst_n in the list -> reacts the instant it falls to 0
        if (!rst_n) begin           // reset must be the first check and must not depend on en
            q <= '0;
        end else if (en) begin      // only load when enabled
            q <= d;
        end                         // en = 0 -> no assignment, q holds
    end
endmodule


// ---- Problem 2: rising edge detector (Mealy FSM) ----
// z pulses high for one cycle each time x goes 0 -> 1
// State = what x was last cycle. Rising edge = state LOW and x = 1 now.
//   state  x | next_state  z
//   LOW    0 | LOW         0
//   LOW    1 | HIGH        1   <- the edge
//   HIGH   0 | LOW         0
//   HIGH   1 | HIGH        0
// Mealy: z depends on state AND input (Moore version needs 3 states: zero / edge / held)
module rising_edge_detector(
    input  logic clk,
    input  logic rst,               // synchronous, active-high
    input  logic x,                 // input signal (e.g. a button)
    output logic z                  // one-cycle pulse on each rising edge
);

    typedef enum logic {LOW, HIGH} statetype;       // enum = named states; logic = 1 bit; LOW = 0, HIGH = 1
    statetype state, next_state;                    // state = current (flip-flop), next_state = computed (comb)

    // State register: the only part with memory
    always_ff @(posedge clk) begin
        if (rst)
            state <= LOW;           // known starting state
        else
            state <= next_state;    // move to the computed next state each edge
    end

    // Next state logic: where to go, based on state + x
    always_comb begin               // assign next_state on every path or you get a latch
        case (state)
            LOW: begin
                if (x) next_state = HIGH;   // x rose
                else next_state = LOW;      // still low
            end
            HIGH: begin
                if (x) next_state = HIGH;   // still held
                else next_state = LOW;      // x fell
            end
            default: begin
                next_state = LOW;           // safety net for unused encodings
            end
        endcase
    end

    // Output logic: reads x directly, which is what makes it Mealy
    always_comb begin
        case (state)
            LOW: begin
                if (x) z = 1'b1;    // was 0, now 1 -> rising edge
                else z = 1'b0;
            end
            HIGH: begin
                z = 1'b0;           // already high last cycle -> not a new edge
            end
            default: begin
                z = 1'b0;
            end
        endcase
    end
endmodule


// ---- Problem 3: parity checker (Moore FSM) ----
// z = 1 if an odd number of 1s has been seen since reset. Starts at 0 (zero 1s = even).
//   state  x | next_state      state | z
//   EVEN   0 | EVEN            EVEN  | 0
//   EVEN   1 | ODD             ODD   | 1
//   ODD    0 | ODD
//   ODD    1 | EVEN
// Encoded (EVEN = 0, ODD = 1): next_state = state ^ x, z = state  -> one XOR + one flip-flop
// Moore: z depends only on state, so it only changes on clock edges (a bit counts once it's clocked in)
module parity_checker(
    input  logic clk,
    input  logic rst,               // synchronous, active-high
    input  logic x,                 // one new bit per clock edge
    output logic z                  // 1 = odd number of 1s so far
);

    // State encodings
    typedef enum logic {EVEN, ODD} stype;           // 1 bit is enough for 2 states; EVEN = 0, ODD = 1
    stype state, next_state;

    // State register
    always_ff @(posedge clk) begin
        if (rst) state <= EVEN;     // no 1s seen yet -> even
        else state <= next_state;
    end

    // Next state/output logic (one block is fine: z is set before the if, never inside it)
    always_comb begin
        case (state)
            EVEN: begin
                z = 1'b0;           // Moore output: depends on state only

                if (x) begin
                    next_state = ODD;       // a new 1 flips the parity
                end else begin
                    next_state = EVEN;      // a 0 doesn't change the count
                end
            end
            
            ODD: begin
                z = 1'b1;

                if (x) begin
                    next_state = EVEN;      // a new 1 flips it back
                end else begin
                    next_state = ODD;
                end
            end

            default: begin
                z = 1'b0;           // recover to the reset state
                next_state = EVEN;
            end 
        endcase
    end
endmodule


// ---- Problem 4: Bruin traffic light (Moore FSM) ----
// One road is always red; green -> yellow -> red before the other road gets green.
// Clock period = 5 s, so yellow lasts exactly one tick.
//   S0: L_B = G, L_W = R   stay while T_B, else -> S1
//   S1: L_B = Y, L_W = R   always -> S2
//   S2: L_B = R, L_W = G   stay while T_W, else -> S3
//   S3: L_B = R, L_W = Y   always -> S0
// Green states only look at their own road's sensor; yellow states ignore both.
module traffic_light(
    input logic T_B, T_W,           // sensors: 1 = students present on Bruin Walk / Westwood Plaza
    input logic clk,                // 5-second clock
    input logic rst,                // synchronous, active-high
    output logic [1:0] L_B, L_W     // light colors, encoded below
);
    localparam logic [1:0] RED    = 2'd0;     // localparam = named constant, can't be changed
    localparam logic [1:0] YELLOW = 2'd1;
    localparam logic [1:0] GREEN  = 2'd2;
    
    typedef enum logic [1:0] {S0, S1, S2, S3} stype;    // 4 states -> 2 bits
    stype state, next_state;

    // State register
    always_ff @(posedge clk) begin
        if (rst) state <= S0;       // start with Bruin Walk green
        else state <= next_state;
    end

    // Next state/output logic: lights depend only on state (Moore); sensors only affect next_state
    always_comb begin
        case (state)
            S0: begin               // Bruin green
                L_B = GREEN;
                L_W = RED;
                if (!T_B) next_state = S1;      // Bruin Walk empty -> start switching
                else next_state = S0;           // traffic on Bruin -> stay green
            end
            S1: begin               // Bruin yellow
                L_B = YELLOW;
                L_W = RED;
                next_state = S2;                // unconditional: yellow lasts one tick
            end
            S2: begin               // Westwood green
                L_B = RED;
                L_W = GREEN;
                if (!T_W) next_state = S3;      // Westwood empty -> start switching
                else next_state = S2;
            end
            S3: begin               // Westwood yellow
                L_B = RED;
                L_W = YELLOW;
                next_state = S0;                // unconditional
            end
            default: begin          // fail-safe: both red, then restart
                L_B = RED;
                L_W = RED;
                next_state = S0;
            end
        endcase
    end
endmodule


// ---- Problem 5: DIY FSM, subway turnstile (Moore FSM) ----
// Tap a card to unlock, push through to lock again.
//   LOCKED:   locked = 1   tap  -> UNLOCKED, push does nothing
//   UNLOCKED: locked = 0   push -> LOCKED,   extra taps do nothing
// Raw tap/push stay high for thousands of cycles, so each goes through a rising_edge_detector
// first -> one pulse per press (hierarchy: built from a module already tested in Problem 2).
//   tap  -> [rising_edge_detector] -> tap_pulse  --\
//                                                   >-> [FSM] -> locked
//   push -> [rising_edge_detector] -> push_pulse --/
module subway_turnstile(
    input logic tap, push,          // raw inputs: card reader, turnstile bar
    input logic rst,
    input logic clk,
    output logic locked             // 1 = bar locked
);

logic tap_pulse, push_pulse;                // internal wires: one-cycle pulses, one per press

// one detector per input; each remembers its own input's previous value
rising_edge_detector tap_edge(
    .clk (clk),
    .rst (rst),
    .x (tap),                               // raw tap in
    .z (tap_pulse)                          // pulse out
);

rising_edge_detector push_edge(
    .clk (clk),
    .rst (rst),
    .x (push),                              // raw push in
    .z (push_pulse)                         // pulse out
);

typedef enum logic {LOCKED, UNLOCKED} stype;    // 2 states -> 1 bit
stype state, next_state;

// State register
always_ff @(posedge clk) begin
    if (rst) state <= LOCKED;               // safe default: start locked
    else state <= next_state;
end 

// Next state/output logic (uses the pulses, not the raw inputs)
always_comb begin
    case (state)
        LOCKED: begin
            locked = 1'b1;
            if (tap_pulse) next_state = UNLOCKED;   // new tap -> unlock
            else next_state = LOCKED;               // pushing while locked does nothing
        end
        UNLOCKED: begin
            locked = 1'b0;
            if (push_pulse) next_state = LOCKED;    // someone walked through -> lock
            else next_state = UNLOCKED;             // extra taps don't stack
        end
        default: begin
            locked = 1'b1;                  // fail-safe: locked
            next_state = LOCKED;
        end
    endcase
end
endmodule
