module moving_average_6 (
    input  logic               clk_44k,
    input  logic signed [15:0] audio_in,
    output logic signed [15:0] audio_out
);

    logic signed [15:0] history [0:4];
    logic signed [18:0] window_sum;

    always_comb begin
        window_sum = audio_in;
        for (int i = 0; i < 5; i++) begin
            window_sum = window_sum + history[i];
        end
    end

    always_ff @(posedge clk_44k) begin
        audio_out <= window_sum / 19'sd6;

        for (int i = 4; i > 0; i--) begin
            history[i] <= history[i-1];
        end
        history[0] <= audio_in;
    end

endmodule