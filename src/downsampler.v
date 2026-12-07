module downsampler
(
    input wire signed [15:0]het_I_in,
    input wire signed [15:0]het_Q_in,
    input wire clk_70M,

    output reg [23:0]downsamp_I_out,
    output reg [23:0]downsamp_Q_out,
    output reg clk_441k,
    output reg clk_44k

);

// ###################### FREQ DIVIDERS #########################

reg [7:0]div_441k;
reg [7:0]div_44k;

always @ (posedge clk_70M)
begin
    if(div_441k < 159) div_441k <= div_441k + 1;
    else div_441k <= 0;
    
    if(div_441k == 0) clk_441k <= 1;
    else clk_441k <= 0;
end

always @ (posedge clk_441k)
begin
    if(div_44k < 9) div_44k <= div_44k + 1;
    else div_44k <= 0;
    
    if(div_44k == 0) clk_44k <= 1;
    else clk_44k <= 0;
end


// ########################### CIC #############################

wire signed [23:0]cic_I_out;
wire signed [23:0]cic_Q_out;

CIC_decim
#(
    .ORDER(3),
    .DELAY(320),
    .IN_MSB(15),
    .OUT_MSB(23)
)
inst_cic_I
( 
    .in(het_I_in),  
    .samp_clk_L(clk_441k),
    .samp_clk_H(clk_70M),				 
    .out(cic_I_out)
);


CIC_decim
#(
    .ORDER(3),
    .DELAY(320),
    .IN_MSB(15),
    .OUT_MSB(23)
)
inst_cic_Q
( 
    .in(het_Q_in),  
    .samp_clk_L(clk_441k),
    .samp_clk_H(clk_70M),				 
    .out(cic_Q_out)
);

// ########################## FIR DECIM #############################


wire signed [23:0]fir_output_I;
wire signed [23:0]fir_output_Q;

fir
#(
	.ORDER(150),
	.IN_MSB(23),
	.OUT_MSB(23),
	.TAPS_MSB(23),
	.GAIN_BITS(4),
	.ROM_FILE("src/fir_coeffs/fir_decim.txt"),
	.SAMP_SKIP(0)
)
inst_fir_1
(
	.clk_H(clk_70M),
	.samp_clk(clk_441k),
	.in_1(cic_I_out),
	.in_2(cic_Q_out),
    .out_1(fir_output_I),
	.out_2(fir_output_Q)
);


localparam NB_DET_TAU_BITS = 9;
localparam NB_SHIFT_BITS   = 2;

reg [NB_DET_TAU_BITS+23:0] nb_itgr_I = 0;
reg [NB_DET_TAU_BITS+23:0] nb_itgr_Q = 0;

wire [23:0] nb_det_I = nb_itgr_I >> NB_DET_TAU_BITS;
wire [23:0] nb_det_Q = nb_itgr_Q >> NB_DET_TAU_BITS;

wire [23:0] abs_I = fir_output_I[23] ? -fir_output_I : fir_output_I;
wire [23:0] abs_Q = fir_output_Q[23] ? -fir_output_Q : fir_output_Q;

wire [23+NB_SHIFT_BITS:0] threshold_I = {nb_det_I, {NB_SHIFT_BITS{1'b0}}};
wire [23+NB_SHIFT_BITS:0] threshold_Q = {nb_det_Q, {NB_SHIFT_BITS{1'b0}}};

wire I_bad = abs_I > threshold_I;
wire Q_bad = abs_Q > threshold_Q;

always @ (posedge clk_441k)
begin

    nb_itgr_I <= nb_itgr_I + abs_I - nb_det_I;
    nb_itgr_Q <= nb_itgr_Q + abs_Q - nb_det_Q;

    if(I_bad || Q_bad)
    begin
        downsamp_I_out <= 0;
        downsamp_Q_out <= 0;
    end
    else
    begin
        downsamp_I_out <= fir_output_I;
        downsamp_Q_out <= fir_output_Q;
    end

end




endmodule