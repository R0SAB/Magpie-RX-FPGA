module s_meter #(
    // One output count = 1/16 octave = approximately 0.3763 dB.
    // -64 preserves the thresholds of the previous S_SHIFT = 4.
    parameter integer S_OFFSET = -58
)
(
    input  wire signed [23:0] amplitude_in,
    output reg         [7:0] s_meter_out,
    input  wire              clk_44k
);

localparam [7:0] S_METER_DELAY = 8'd188;

// Full positive detector range, including the integrator's 12 fractional bits.
// Independent of calibration: no clipping at the old S_SHIFT-dependent limit.
localparam signed [35:0] ITGR_MAX = 36'sh7_FFFF_FFFF;

reg signed [23:0] detector;
reg signed [35:0] itgr;
reg signed [35:0] itgr_next;
wire signed [23:0] itgr_out;
assign itgr_out = $signed(itgr[35:12]);

always @*
begin
    itgr_next = itgr + $signed({{12{detector[23]}}, detector})
                     - $signed({{12{itgr_out[23]}}, itgr_out});
    if (itgr_next > ITGR_MAX)
        itgr_next = ITGR_MAX;
    else if (itgr_next < 36'sd0)
        itgr_next = 36'sd0;
end

// floor(16 * log2(1 + address/256)), evaluated offline.
// This is a combinational 256 x 4-bit lookup table, not runtime real arithmetic.
function automatic [3:0] log2_fraction(input [7:0] address);
begin
    case (address)
            8'd0: log2_fraction = 4'd0;
            8'd1: log2_fraction = 4'd0;
            8'd2: log2_fraction = 4'd0;
            8'd3: log2_fraction = 4'd0;
            8'd4: log2_fraction = 4'd0;
            8'd5: log2_fraction = 4'd0;
            8'd6: log2_fraction = 4'd0;
            8'd7: log2_fraction = 4'd0;
            8'd8: log2_fraction = 4'd0;
            8'd9: log2_fraction = 4'd0;
            8'd10: log2_fraction = 4'd0;
            8'd11: log2_fraction = 4'd0;
            8'd12: log2_fraction = 4'd1;
            8'd13: log2_fraction = 4'd1;
            8'd14: log2_fraction = 4'd1;
            8'd15: log2_fraction = 4'd1;
            8'd16: log2_fraction = 4'd1;
            8'd17: log2_fraction = 4'd1;
            8'd18: log2_fraction = 4'd1;
            8'd19: log2_fraction = 4'd1;
            8'd20: log2_fraction = 4'd1;
            8'd21: log2_fraction = 4'd1;
            8'd22: log2_fraction = 4'd1;
            8'd23: log2_fraction = 4'd1;
            8'd24: log2_fraction = 4'd2;
            8'd25: log2_fraction = 4'd2;
            8'd26: log2_fraction = 4'd2;
            8'd27: log2_fraction = 4'd2;
            8'd28: log2_fraction = 4'd2;
            8'd29: log2_fraction = 4'd2;
            8'd30: log2_fraction = 4'd2;
            8'd31: log2_fraction = 4'd2;
            8'd32: log2_fraction = 4'd2;
            8'd33: log2_fraction = 4'd2;
            8'd34: log2_fraction = 4'd2;
            8'd35: log2_fraction = 4'd2;
            8'd36: log2_fraction = 4'd3;
            8'd37: log2_fraction = 4'd3;
            8'd38: log2_fraction = 4'd3;
            8'd39: log2_fraction = 4'd3;
            8'd40: log2_fraction = 4'd3;
            8'd41: log2_fraction = 4'd3;
            8'd42: log2_fraction = 4'd3;
            8'd43: log2_fraction = 4'd3;
            8'd44: log2_fraction = 4'd3;
            8'd45: log2_fraction = 4'd3;
            8'd46: log2_fraction = 4'd3;
            8'd47: log2_fraction = 4'd3;
            8'd48: log2_fraction = 4'd3;
            8'd49: log2_fraction = 4'd4;
            8'd50: log2_fraction = 4'd4;
            8'd51: log2_fraction = 4'd4;
            8'd52: log2_fraction = 4'd4;
            8'd53: log2_fraction = 4'd4;
            8'd54: log2_fraction = 4'd4;
            8'd55: log2_fraction = 4'd4;
            8'd56: log2_fraction = 4'd4;
            8'd57: log2_fraction = 4'd4;
            8'd58: log2_fraction = 4'd4;
            8'd59: log2_fraction = 4'd4;
            8'd60: log2_fraction = 4'd4;
            8'd61: log2_fraction = 4'd4;
            8'd62: log2_fraction = 4'd5;
            8'd63: log2_fraction = 4'd5;
            8'd64: log2_fraction = 4'd5;
            8'd65: log2_fraction = 4'd5;
            8'd66: log2_fraction = 4'd5;
            8'd67: log2_fraction = 4'd5;
            8'd68: log2_fraction = 4'd5;
            8'd69: log2_fraction = 4'd5;
            8'd70: log2_fraction = 4'd5;
            8'd71: log2_fraction = 4'd5;
            8'd72: log2_fraction = 4'd5;
            8'd73: log2_fraction = 4'd5;
            8'd74: log2_fraction = 4'd5;
            8'd75: log2_fraction = 4'd5;
            8'd76: log2_fraction = 4'd6;
            8'd77: log2_fraction = 4'd6;
            8'd78: log2_fraction = 4'd6;
            8'd79: log2_fraction = 4'd6;
            8'd80: log2_fraction = 4'd6;
            8'd81: log2_fraction = 4'd6;
            8'd82: log2_fraction = 4'd6;
            8'd83: log2_fraction = 4'd6;
            8'd84: log2_fraction = 4'd6;
            8'd85: log2_fraction = 4'd6;
            8'd86: log2_fraction = 4'd6;
            8'd87: log2_fraction = 4'd6;
            8'd88: log2_fraction = 4'd6;
            8'd89: log2_fraction = 4'd6;
            8'd90: log2_fraction = 4'd6;
            8'd91: log2_fraction = 4'd7;
            8'd92: log2_fraction = 4'd7;
            8'd93: log2_fraction = 4'd7;
            8'd94: log2_fraction = 4'd7;
            8'd95: log2_fraction = 4'd7;
            8'd96: log2_fraction = 4'd7;
            8'd97: log2_fraction = 4'd7;
            8'd98: log2_fraction = 4'd7;
            8'd99: log2_fraction = 4'd7;
            8'd100: log2_fraction = 4'd7;
            8'd101: log2_fraction = 4'd7;
            8'd102: log2_fraction = 4'd7;
            8'd103: log2_fraction = 4'd7;
            8'd104: log2_fraction = 4'd7;
            8'd105: log2_fraction = 4'd7;
            8'd106: log2_fraction = 4'd7;
            8'd107: log2_fraction = 4'd8;
            8'd108: log2_fraction = 4'd8;
            8'd109: log2_fraction = 4'd8;
            8'd110: log2_fraction = 4'd8;
            8'd111: log2_fraction = 4'd8;
            8'd112: log2_fraction = 4'd8;
            8'd113: log2_fraction = 4'd8;
            8'd114: log2_fraction = 4'd8;
            8'd115: log2_fraction = 4'd8;
            8'd116: log2_fraction = 4'd8;
            8'd117: log2_fraction = 4'd8;
            8'd118: log2_fraction = 4'd8;
            8'd119: log2_fraction = 4'd8;
            8'd120: log2_fraction = 4'd8;
            8'd121: log2_fraction = 4'd8;
            8'd122: log2_fraction = 4'd8;
            8'd123: log2_fraction = 4'd9;
            8'd124: log2_fraction = 4'd9;
            8'd125: log2_fraction = 4'd9;
            8'd126: log2_fraction = 4'd9;
            8'd127: log2_fraction = 4'd9;
            8'd128: log2_fraction = 4'd9;
            8'd129: log2_fraction = 4'd9;
            8'd130: log2_fraction = 4'd9;
            8'd131: log2_fraction = 4'd9;
            8'd132: log2_fraction = 4'd9;
            8'd133: log2_fraction = 4'd9;
            8'd134: log2_fraction = 4'd9;
            8'd135: log2_fraction = 4'd9;
            8'd136: log2_fraction = 4'd9;
            8'd137: log2_fraction = 4'd9;
            8'd138: log2_fraction = 4'd9;
            8'd139: log2_fraction = 4'd10;
            8'd140: log2_fraction = 4'd10;
            8'd141: log2_fraction = 4'd10;
            8'd142: log2_fraction = 4'd10;
            8'd143: log2_fraction = 4'd10;
            8'd144: log2_fraction = 4'd10;
            8'd145: log2_fraction = 4'd10;
            8'd146: log2_fraction = 4'd10;
            8'd147: log2_fraction = 4'd10;
            8'd148: log2_fraction = 4'd10;
            8'd149: log2_fraction = 4'd10;
            8'd150: log2_fraction = 4'd10;
            8'd151: log2_fraction = 4'd10;
            8'd152: log2_fraction = 4'd10;
            8'd153: log2_fraction = 4'd10;
            8'd154: log2_fraction = 4'd10;
            8'd155: log2_fraction = 4'd10;
            8'd156: log2_fraction = 4'd10;
            8'd157: log2_fraction = 4'd11;
            8'd158: log2_fraction = 4'd11;
            8'd159: log2_fraction = 4'd11;
            8'd160: log2_fraction = 4'd11;
            8'd161: log2_fraction = 4'd11;
            8'd162: log2_fraction = 4'd11;
            8'd163: log2_fraction = 4'd11;
            8'd164: log2_fraction = 4'd11;
            8'd165: log2_fraction = 4'd11;
            8'd166: log2_fraction = 4'd11;
            8'd167: log2_fraction = 4'd11;
            8'd168: log2_fraction = 4'd11;
            8'd169: log2_fraction = 4'd11;
            8'd170: log2_fraction = 4'd11;
            8'd171: log2_fraction = 4'd11;
            8'd172: log2_fraction = 4'd11;
            8'd173: log2_fraction = 4'd11;
            8'd174: log2_fraction = 4'd11;
            8'd175: log2_fraction = 4'd12;
            8'd176: log2_fraction = 4'd12;
            8'd177: log2_fraction = 4'd12;
            8'd178: log2_fraction = 4'd12;
            8'd179: log2_fraction = 4'd12;
            8'd180: log2_fraction = 4'd12;
            8'd181: log2_fraction = 4'd12;
            8'd182: log2_fraction = 4'd12;
            8'd183: log2_fraction = 4'd12;
            8'd184: log2_fraction = 4'd12;
            8'd185: log2_fraction = 4'd12;
            8'd186: log2_fraction = 4'd12;
            8'd187: log2_fraction = 4'd12;
            8'd188: log2_fraction = 4'd12;
            8'd189: log2_fraction = 4'd12;
            8'd190: log2_fraction = 4'd12;
            8'd191: log2_fraction = 4'd12;
            8'd192: log2_fraction = 4'd12;
            8'd193: log2_fraction = 4'd12;
            8'd194: log2_fraction = 4'd13;
            8'd195: log2_fraction = 4'd13;
            8'd196: log2_fraction = 4'd13;
            8'd197: log2_fraction = 4'd13;
            8'd198: log2_fraction = 4'd13;
            8'd199: log2_fraction = 4'd13;
            8'd200: log2_fraction = 4'd13;
            8'd201: log2_fraction = 4'd13;
            8'd202: log2_fraction = 4'd13;
            8'd203: log2_fraction = 4'd13;
            8'd204: log2_fraction = 4'd13;
            8'd205: log2_fraction = 4'd13;
            8'd206: log2_fraction = 4'd13;
            8'd207: log2_fraction = 4'd13;
            8'd208: log2_fraction = 4'd13;
            8'd209: log2_fraction = 4'd13;
            8'd210: log2_fraction = 4'd13;
            8'd211: log2_fraction = 4'd13;
            8'd212: log2_fraction = 4'd13;
            8'd213: log2_fraction = 4'd13;
            8'd214: log2_fraction = 4'd14;
            8'd215: log2_fraction = 4'd14;
            8'd216: log2_fraction = 4'd14;
            8'd217: log2_fraction = 4'd14;
            8'd218: log2_fraction = 4'd14;
            8'd219: log2_fraction = 4'd14;
            8'd220: log2_fraction = 4'd14;
            8'd221: log2_fraction = 4'd14;
            8'd222: log2_fraction = 4'd14;
            8'd223: log2_fraction = 4'd14;
            8'd224: log2_fraction = 4'd14;
            8'd225: log2_fraction = 4'd14;
            8'd226: log2_fraction = 4'd14;
            8'd227: log2_fraction = 4'd14;
            8'd228: log2_fraction = 4'd14;
            8'd229: log2_fraction = 4'd14;
            8'd230: log2_fraction = 4'd14;
            8'd231: log2_fraction = 4'd14;
            8'd232: log2_fraction = 4'd14;
            8'd233: log2_fraction = 4'd14;
            8'd234: log2_fraction = 4'd14;
            8'd235: log2_fraction = 4'd15;
            8'd236: log2_fraction = 4'd15;
            8'd237: log2_fraction = 4'd15;
            8'd238: log2_fraction = 4'd15;
            8'd239: log2_fraction = 4'd15;
            8'd240: log2_fraction = 4'd15;
            8'd241: log2_fraction = 4'd15;
            8'd242: log2_fraction = 4'd15;
            8'd243: log2_fraction = 4'd15;
            8'd244: log2_fraction = 4'd15;
            8'd245: log2_fraction = 4'd15;
            8'd246: log2_fraction = 4'd15;
            8'd247: log2_fraction = 4'd15;
            8'd248: log2_fraction = 4'd15;
            8'd249: log2_fraction = 4'd15;
            8'd250: log2_fraction = 4'd15;
            8'd251: log2_fraction = 4'd15;
            8'd252: log2_fraction = 4'd15;
            8'd253: log2_fraction = 4'd15;
            8'd254: log2_fraction = 4'd15;
            8'd255: log2_fraction = 4'd15;
        default: log2_fraction = 4'd0;
    endcase
end
endfunction

integer bit_index;
integer msb_index;
reg [34:0] normalized;
reg [3:0] fraction;
reg signed [39:0] calibrated_level;
reg [7:0] s_meter_next;
reg [7:0] s_meter_raw;
reg [7:0] s_meter_delay;

always @*
begin
    msb_index = 0;
    normalized = 35'd0;
    fraction = 4'd0;
    calibrated_level = 40'sd0;
    s_meter_next = 8'd0;

    // Zero always means zero, even with a positive calibration offset.
    if (itgr > 36'sd0)
    begin
        // Ascending priority encoder: the highest set bit wins.
        for (bit_index = 0; bit_index < 35; bit_index = bit_index + 1)
            if (itgr[bit_index])
                msb_index = bit_index;

        // Move the leading 1 to bit 34; the next 8 bits address the LUT.
        // Keep the fractional integrator bits, especially for weak signals.
        normalized = itgr[34:0] << (34 - msb_index);
        fraction = log2_fraction(normalized[33:26]);

        // itgr represents amplitude * 4096, hence the exponent correction -12.
        // Signed, wide arithmetic keeps calibration ahead of saturation.
        calibrated_level = (40'(msb_index) - 40'sd12) * 40'sd16
                         + $signed({36'd0, fraction}) + 40'(S_OFFSET);

        if (calibrated_level < 40'sd0)
            s_meter_next = 8'd0;
        else if (calibrated_level > 40'sd255)
            s_meter_next = 8'd255;
        else
            s_meter_next = calibrated_level[7:0];
    end
end

// FPGA power-up values; the interface retains its original lack of a reset pin.
initial
begin
    detector = 24'sd0;
    itgr = 36'sd0;
    s_meter_raw = 8'd0;
    s_meter_out = 8'd0;
    s_meter_delay = 8'd0;
end

always @(posedge clk_44k)
begin
    // Amplitude detector unchanged. The most-negative input remains an overload.
    if (amplitude_in[23])
        detector <= -amplitude_in;
    else
        detector <= amplitude_in;

    itgr <= itgr_next;
    s_meter_raw <= s_meter_next;

    // Fast attack, slow decay: one NEW scale count per 188 clocks.
    if (s_meter_out < s_meter_raw)
    begin
        s_meter_out <= s_meter_raw;
        s_meter_delay <= 8'd0;
    end
    else if (s_meter_out > s_meter_raw)
    begin
        if (s_meter_delay == S_METER_DELAY - 8'd1)
        begin
            s_meter_out <= s_meter_out - 8'd1;
            s_meter_delay <= 8'd0;
        end
        else
            s_meter_delay <= s_meter_delay + 8'd1;
    end
    else
        s_meter_delay <= 8'd0;
end

endmodule
