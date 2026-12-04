module soft_clip #(
    // Valid range: 1..15. Larger values give a wider, softer knee.
    parameter integer KNEE_BITS = 14
)(
    input  logic               samp_clk,
    input  logic signed [15:0] audio_in,
    output logic signed [15:0] audio_out
);
    localparam logic [16:0] FULL_SCALE = 17'd32768;
    localparam logic [16:0] KNEE_WIDTH = 17'd1 << KNEE_BITS;
    localparam logic [16:0] THRESHOLD  = FULL_SCALE - KNEE_WIDTH;
    localparam logic [15:0] CEILING    = FULL_SCALE - (KNEE_WIDTH >> 1);

    // Extend before negating so that abs(-32768) is representable.
    logic signed [16:0] x_ext;
    logic [16:0] abs_in;
    assign x_ext  = {audio_in[15], audio_in};
    assign abs_in = x_ext[16] ? -x_ext : x_ext;

    logic [16:0] abs_d1, abs_d2;
    logic sign_d1, sign_d2;
    logic [KNEE_BITS-1:0] q_d1;
    logic [2*KNEE_BITS-1:0] square_d2;
    logic [15:0] limited;

    // In the knee, subtract floor(q*q / (2*KNEE_WIDTH)) from the ceiling.
    assign limited = (abs_d2 <= THRESHOLD)
                   ? abs_d2[15:0]
                   : CEILING - (square_d2 >> (KNEE_BITS + 1));

    always_ff @(posedge samp_clk) begin
        // Stage 1: q is strictly less than KNEE_WIDTH above the threshold.
        abs_d1  <= abs_in;
        sign_d1 <= audio_in[15];
        q_d1    <= (abs_in > THRESHOLD) ? (FULL_SCALE - abs_in) : '0;

        // Stage 2: square the distance from full scale.
        square_d2 <= q_d1 * q_d1;
        abs_d2    <= abs_d1;
        sign_d2   <= sign_d1;

        // Stage 3: restore the sign of the corresponding input sample.
        audio_out <= sign_d2 ? -$signed(limited) : $signed(limited);
    end
endmodule
