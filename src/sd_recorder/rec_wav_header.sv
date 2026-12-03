// Minimal RIFF/WAVE PCM header. Address 0..43; little-endian byte order.
module rec_wav_header #(parameter integer SAMPLE_RATE_HZ=11025) (input wire [5:0] addr,input wire [31:0] payload,output reg [7:0] value);
    reg [31:0] word_value;
    always @* begin
        case(addr[5:2])
            0: word_value=32'h46464952; // RIFF
            1: word_value=payload+36;
            2: word_value=32'h45564157; // WAVE
            3: word_value=32'h20746D66; // fmt
            4: word_value=16;
            5: word_value=32'h00010001;
            6: word_value=SAMPLE_RATE_HZ;
            7: word_value=2*SAMPLE_RATE_HZ;
            8: word_value=32'h00100002;
            9: word_value=32'h61746164; // data
            default: word_value=payload;
        endcase
        value=word_value >> {addr[1:0],3'b000};
    end
endmodule
