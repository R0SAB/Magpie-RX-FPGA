// A ready/valid transfer captures one complete PCM word. The following two
// edges write its bytes into bank 1 of the synchronous sector RAM.
module rec_wav_packer(
    input wire clk, begin_file, sector_saved, allow_samples,
    input wire sample_valid, input wire [15:0] sample_data,
    output wire sample_ready, writing,
    output wire [8:0] addr, output wire [7:0] wd,
    output reg [9:0] fill=0, output reg [31:0] payload=0,
    output wire size_limit
);
    localparam IDLE=0, LOW_BYTE=1, HIGH_BYTE=2;
    reg [1:0] phase=IDLE;
    reg [15:0] word_hold;
    // Largest even payload whose file length fits the writer's 32-bit size.
    assign size_limit = payload >= 32'hffffffd2;
    assign sample_ready = allow_samples && phase==IDLE && !fill[9] && !size_limit;
    assign writing = phase!=IDLE;
    assign addr = {fill[8:1],phase==HIGH_BYTE};
    assign wd = phase==HIGH_BYTE ? word_hold[15:8] : word_hold[7:0];
    always @(posedge clk) begin
        if(begin_file) begin
            phase<=IDLE;
            fill<=44;
            payload<=0;
        end else if(sector_saved) fill<=0;
        else case(phase)
            IDLE: if(sample_valid && sample_ready) begin
                word_hold<=sample_data;
                phase<=LOW_BYTE;
            end
            LOW_BYTE: phase<=HIGH_BYTE;
            HIGH_BYTE: begin
                fill<=fill+2'd2;
                payload<=payload+2'd2;
                phase<=IDLE;
            end
            default: phase<=IDLE;
        endcase
    end
endmodule
