// Mode 0. "slow" may change between bytes. MOSI idles high.
module rec_spi_byte #(parameter integer CLK_HZ=27000000)(
    input wire clk, slow, launch, input wire [7:0] tx,
    input wire miso, output reg mosi=1, output reg sck=0,
    output reg [7:0] rx=0, output reg done=0
);
    localparam integer INIT_HALF=(CLK_HZ+639999)/640000;
    localparam integer RUN_HALF=(CLK_HZ+31999999)/32000000;
    localparam integer CW=INIT_HALF>1 ? $clog2(INIT_HALF) : 1;
    reg [CW-1:0] ticks=0;
    wire [CW-1:0] reload=slow ? INIT_HALF-1 : RUN_HALF-1;
    reg [7:0] shift=0;
    reg [2:0] bit_no=0;
    reg running=0;
    always @(posedge clk) begin
        done<=0;
        if (!running && launch) begin
            shift<=tx; mosi<=tx[7]; bit_no<=7;
            ticks<=reload; running<=1;
        end else if (running) begin
            if (ticks!=0) ticks<=ticks-1'b1;
            else begin
                ticks<=reload; sck<=~sck;
                if (!sck) rx<={rx[6:0],miso};
                else if (bit_no==0) begin
                    mosi<=1; done<=1; running<=0;
                end else begin
                    shift<={shift[6:0],1'b1}; mosi<=shift[6]; bit_no<=bit_no-1'b1;
                end
            end
        end
    end
endmodule
