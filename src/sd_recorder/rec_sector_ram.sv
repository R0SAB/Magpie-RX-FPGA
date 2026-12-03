// Bank 0 metadata, bank 1 WAV data. One synchronous port, time shared.
module rec_sector_ram(input wire clk, input wire [9:0] addr,
    input wire we,input wire [7:0] wd,output reg [7:0] rd);
    reg [7:0] bytes[0:1023];
    always @(posedge clk) begin
        if(we) bytes[addr]<=wd;
        rd<=bytes[addr];
    end
endmodule
