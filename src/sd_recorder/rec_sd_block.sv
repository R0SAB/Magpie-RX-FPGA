// Audio-block done releases sector RAM; CS stays low until audio-end completes.
// op: 0 init, 1 read, 2 write, 3 status, 4 consecutive CMD25 audio block, 5 end stream. Shared sector RAM has synchronous read.
module rec_sd_block #(parameter integer CLK_HZ=27000000)(
    input wire clk, request, input wire [2:0] op, input wire [31:0] lba,
    output reg done=0, output reg [7:0] error=0, output reg [31:0] last_lba=0,
    output reg [8:0] addr=0, output reg we=0, output reg [7:0] wd=0,
    input wire [7:0] rd, input wire miso, output wire mosi,sck, output reg cs=1
);
reg slow=1, launch=0;
reg [7:0] tx=8'hff;
wire [7:0] rx;
wire byte_done;
rec_spi_byte #(.CLK_HZ(CLK_HZ)) phy(clk,slow,launch,tx,miso,mosi,sck,rx,byte_done);
localparam [2:0] OP_AUDIO_BLOCK=4, OP_AUDIO_END=5;
reg [2:0] operation=0;
reg stream_open=0;
reg [31:0] argument=0, ext=0;
reg [5:0] command=0;
reg [7:0] count=0, response=0;
reg [39:0] packet=0;
reg [6:0] crc7=0;
reg [15:0] crc=0;
reg [127:0] csd=0;
reg [8:0] index=0;
reg [31:0] elapsed=0;
reg timing=0;
always @(posedge clk)
    if (!timing) elapsed<=0;
    else if (elapsed<CLK_HZ*2) elapsed<=elapsed+1'b1;
wire timeout=elapsed>=CLK_HZ*2;
function automatic [6:0] next7(input [6:0] prior,input [7:0] b);
    integer i; reg [6:0] x;
    begin x=prior;
    for(i=7;i>=0;i=i-1) x={x[5:0],1'b0} ^ ((x[6]^b[i])?7'h09:0);
    next7=x; end
endfunction
function automatic [15:0] next16(input [15:0] prior,input [7:0] b);
    integer i; reg [15:0] x;
    begin x=prior;
    for(i=7;i>=0;i=i-1) x={x[14:0],1'b0} ^ ((x[15]^b[i])?16'h1021:0);
    next16=x; end
endfunction

localparam [6:0] S_IDLE = 7'd0;
localparam [6:0] S_IDLE_1 = 7'd1;
localparam [6:0] S_IDLE_2 = 7'd2;
localparam [6:0] S_IDLE_3 = 7'd3;
localparam [6:0] S_IDLE_4 = 7'd4;
localparam [6:0] S_IDLE_5 = 7'd5;
localparam [6:0] S_IDLE_6 = 7'd6;
localparam [6:0] S_IDLE_7 = 7'd7;
localparam [6:0] S_READ_LOOP = 7'd8;
localparam [6:0] S_READ_LOOP_1 = 7'd9;
localparam [6:0] S_READ_LOOP_2 = 7'd10;
localparam [6:0] S_READ_LOOP_3 = 7'd11;
localparam [6:0] S_READ_CRC = 7'd12;
localparam [6:0] S_READ_CRC_1 = 7'd13;
localparam [6:0] S_READ_CRC_2 = 7'd14;
localparam [6:0] S_READ_CRC_3 = 7'd15;
localparam [6:0] S_READ_CRC_4 = 7'd16;
localparam [6:0] S_WRITE_DATA = 7'd17;
localparam [6:0] S_WRITE_DATA_1 = 7'd18;
localparam [6:0] S_WRITE_LOOP = 7'd19;
localparam [6:0] S_WRITE_LOOP_1 = 7'd20;
localparam [6:0] S_WRITE_LOOP_2 = 7'd21;
localparam [6:0] S_WRITE_LOOP_3 = 7'd22;
localparam [6:0] S_WRITE_LOOP_4 = 7'd23;
localparam [6:0] S_WRITE_LOOP_5 = 7'd24;
localparam [6:0] S_WRITE_CRC = 7'd25;
localparam [6:0] S_WRITE_CRC_1 = 7'd26;
localparam [6:0] S_WRITE_CRC_2 = 7'd27;
localparam [6:0] S_WRITE_CRC_3 = 7'd28;
localparam [6:0] S_DATA_RESPONSE = 7'd29;
localparam [6:0] S_DATA_RESPONSE_1 = 7'd30;
localparam [6:0] S_DATA_RESPONSE_2 = 7'd31;
localparam [6:0] S_DATA_RESPONSE_3 = 7'd32;
localparam [6:0] S_BUSY_WAIT = 7'd33;
localparam [6:0] S_BUSY_WAIT_1 = 7'd34;
localparam [6:0] S_BUSY_WAIT_2 = 7'd35;
localparam [6:0] S_CHECK_STATUS = 7'd36;
localparam [6:0] S_CHECK_STATUS_1 = 7'd37;
localparam [6:0] S_CHECK_STATUS_2 = 7'd38;
localparam [6:0] S_CHECK_STATUS_3 = 7'd39;
localparam [6:0] S_CHECK_STATUS_4 = 7'd40;
localparam [6:0] S_CHECK_STATUS_5 = 7'd41;
localparam [6:0] S_INITIALIZE = 7'd42;
localparam [6:0] S_INITIALIZE_1 = 7'd43;
localparam [6:0] S_POWER_CLOCKS = 7'd44;
localparam [6:0] S_POWER_CLOCKS_1 = 7'd45;
localparam [6:0] S_POWER_CLOCKS_2 = 7'd46;
localparam [6:0] S_POWER_CLOCKS_3 = 7'd47;
localparam [6:0] S_POWER_CLOCKS_4 = 7'd48;
localparam [6:0] S_POWER_CLOCKS_5 = 7'd49;
localparam [6:0] S_POWER_CLOCKS_6 = 7'd50;
localparam [6:0] S_POWER_CLOCKS_7 = 7'd51;
localparam [6:0] S_POWER_CLOCKS_8 = 7'd52;
localparam [6:0] S_POWER_CLOCKS_9 = 7'd53;
localparam [6:0] S_INIT_LOOP = 7'd54;
localparam [6:0] S_INIT_LOOP_1 = 7'd55;
localparam [6:0] S_INIT_LOOP_2 = 7'd56;
localparam [6:0] S_INIT_LOOP_3 = 7'd57;
localparam [6:0] S_INIT_LOOP_4 = 7'd58;
localparam [6:0] S_INIT_LOOP_5 = 7'd59;
localparam [6:0] S_INIT_LOOP_6 = 7'd60;
localparam [6:0] S_INIT_LOOP_7 = 7'd61;
localparam [6:0] S_INIT_LOOP_8 = 7'd62;
localparam [6:0] S_INIT_LOOP_9 = 7'd63;
localparam [6:0] S_INIT_LOOP_10 = 7'd64;
localparam [6:0] S_INIT_LOOP_11 = 7'd65;
localparam [6:0] S_INIT_LOOP_12 = 7'd66;
localparam [6:0] S_INIT_LOOP_13 = 7'd67;
localparam [6:0] S_INIT_LOOP_14 = 7'd68;
localparam [6:0] S_INIT_LOOP_15 = 7'd69;
localparam [6:0] S_INIT_LOOP_16 = 7'd70;
localparam [6:0] S_INIT_LOOP_17 = 7'd71;
localparam [6:0] S_CSD_LOOP = 7'd72;
localparam [6:0] S_CSD_LOOP_1 = 7'd73;
localparam [6:0] S_CSD_LOOP_2 = 7'd74;
localparam [6:0] S_CSD_LOOP_3 = 7'd75;
localparam [6:0] S_CSD_LOOP_4 = 7'd76;
localparam [6:0] S_CSD_LOOP_5 = 7'd77;
localparam [6:0] S_CSD_LOOP_6 = 7'd78;
localparam [6:0] S_CSD_LOOP_7 = 7'd79;
localparam [6:0] S_CSD_LOOP_8 = 7'd80;
localparam [6:0] S_TOKEN = 7'd81;
localparam [6:0] S_TOKEN_1 = 7'd82;
localparam [6:0] S_TOKEN_2 = 7'd83;
localparam [6:0] S_TOKEN_3 = 7'd84;
localparam [6:0] S_TOKEN_4 = 7'd85;
localparam [6:0] S_EXTRA = 7'd86;
localparam [6:0] S_EXTRA_LOOP = 7'd87;
localparam [6:0] S_EXTRA_LOOP_1 = 7'd88;
localparam [6:0] S_EXTRA_LOOP_2 = 7'd89;
localparam [6:0] S_CMD = 7'd90;
localparam [6:0] S_CMD_1 = 7'd91;
localparam [6:0] S_CMD_LOOP = 7'd92;
localparam [6:0] S_CMD_LOOP_1 = 7'd93;
localparam [6:0] S_CMD_LOOP_2 = 7'd94;
localparam [6:0] S_CMD_LOOP_3 = 7'd95;
localparam [6:0] S_CMD_LOOP_4 = 7'd96;
localparam [6:0] S_CMD_LOOP_5 = 7'd97;
localparam [6:0] S_RESPONSE_LOOP = 7'd98;
localparam [6:0] S_RESPONSE_LOOP_1 = 7'd99;
localparam [6:0] S_RESPONSE_LOOP_2 = 7'd100;
localparam [6:0] S_RESPONSE_LOOP_3 = 7'd101;
localparam [6:0] S_RESPONSE_LOOP_4 = 7'd102;
localparam [6:0] S_GOT_RESPONSE = 7'd103;
localparam [6:0] S_FF = 7'd104;
localparam [6:0] S_FF_1 = 7'd105;
localparam [6:0] S_FF_2 = 7'd106;
localparam [6:0] S_SEND = 7'd107;
localparam [6:0] S_SEND_1 = 7'd108;
localparam [6:0] S_SEND_2 = 7'd109;
localparam [6:0] S_NO_CARD = 7'd110;
localparam [6:0] S_UNSUPPORTED = 7'd111;
localparam [6:0] S_PROTECTED_CARD = 7'd112;
localparam [6:0] S_TIME_ERROR = 7'd113;
localparam [6:0] S_STATUS_ERROR = 7'd114;
localparam [6:0] S_CRC_ERROR = 7'd115;
localparam [6:0] S_FINISH = 7'd116;
localparam [6:0] S_FINISH_1 = 7'd117;
localparam [6:0] S_FINISH_2 = 7'd118;
localparam [6:0] S_BLOCK_DONE=119, S_STOP_TOKEN=120, S_STOP_GAP=121,
                 S_REJECT_WAIT=122, S_REJECT_READY=123, S_ABORT_RESPONSE=124;
reg [6:0] state = S_IDLE;
reg [6:0] return_cmd = 0;
reg [6:0] return_token = 0;
reg [6:0] return_ff = 0;
reg [6:0] return_send = 0;
reg [6:0] return_extra = 0;
always @(posedge clk) begin
    done<=0; launch<=0; we<=0;
    case (state)
        S_IDLE: begin
            state <= (request) ? S_IDLE_1 : S_IDLE;
        end
        S_IDLE_1: begin
            operation <= op;
            error <= 0;
            timing <= 1;
            if(stream_open && op==OP_AUDIO_BLOCK) state <= S_IDLE_6;
            else if(stream_open && op==OP_AUDIO_END) state <= S_STOP_TOKEN;
            else if(stream_open || op==OP_AUDIO_END) state <= S_STATUS_ERROR;
            else state <= (op==0) ? S_INITIALIZE : S_IDLE_2;
        end
        S_IDLE_2: begin
            cs <= 0;
            state <= (op==3) ? S_CHECK_STATUS : S_IDLE_3;
        end
        S_IDLE_3: begin
            command <= op==1 ? 17 : op==OP_AUDIO_BLOCK ? 25 : 24;
            argument <= lba;
            state <= S_IDLE_4;
        end
        S_IDLE_4: begin
            return_cmd <= S_IDLE_5;
            state <= S_CMD;
        end
        S_IDLE_5: begin
            state <= (response!=0) ? S_STATUS_ERROR : S_IDLE_6;
        end
        S_IDLE_6: begin
            index <= 0;
            crc <= 0;
            if(operation==OP_AUDIO_BLOCK) begin
                stream_open <= 1;
                return_ff <= S_WRITE_DATA;
                state <= S_FF;
            end else state <= (operation==2) ? S_WRITE_DATA : S_IDLE_7;
        end
        S_IDLE_7: begin
            return_token <= S_READ_LOOP;
            state <= S_TOKEN;
        end
        S_READ_LOOP: begin
            return_ff <= S_READ_LOOP_1;
            state <= S_FF;
        end
        S_READ_LOOP_1: begin
            addr <= index;
            wd <= rx;
            we <= 1;
            crc <= next16(crc,rx);
            state <= S_READ_LOOP_2;
        end
        S_READ_LOOP_2: begin
            state <= (index==511) ? S_READ_CRC : S_READ_LOOP_3;
        end
        S_READ_LOOP_3: begin
            index <= index+1'b1;
            state <= S_READ_LOOP;
        end
        S_READ_CRC: begin
            return_ff <= S_READ_CRC_1;
            state <= S_FF;
        end
        S_READ_CRC_1: begin
            state <= (rx!=crc[15:8]) ? S_CRC_ERROR : S_READ_CRC_2;
        end
        S_READ_CRC_2: begin
            return_ff <= S_READ_CRC_3;
            state <= S_FF;
        end
        S_READ_CRC_3: begin
            state <= (rx!=crc[7:0]) ? S_CRC_ERROR : S_READ_CRC_4;
        end
        S_READ_CRC_4: begin
            state <= S_FINISH;
        end
        // Send data token, payload and CRC; then require card status.
        S_WRITE_DATA: begin
            tx <= stream_open ? 8'hfc : 8'hfe;
            state <= S_WRITE_DATA_1;
        end
        S_WRITE_DATA_1: begin
            return_send <= S_WRITE_LOOP;
            state <= S_SEND;
        end
        S_WRITE_LOOP: begin
            addr <= index;
            state <= S_WRITE_LOOP_1;
        end
        S_WRITE_LOOP_1: begin
            state <= S_WRITE_LOOP_2;
        end
        S_WRITE_LOOP_2: begin
            tx <= rd;
            crc <= next16(crc,rd);
            state <= S_WRITE_LOOP_3;
        end
        S_WRITE_LOOP_3: begin
            return_send <= S_WRITE_LOOP_4;
            state <= S_SEND;
        end
        S_WRITE_LOOP_4: begin
            state <= (index==511) ? S_WRITE_CRC : S_WRITE_LOOP_5;
        end
        S_WRITE_LOOP_5: begin
            index <= index+1'b1;
            state <= S_WRITE_LOOP;
        end
        S_WRITE_CRC: begin
            tx <= crc[15:8];
            state <= S_WRITE_CRC_1;
        end
        S_WRITE_CRC_1: begin
            return_send <= S_WRITE_CRC_2;
            state <= S_SEND;
        end
        S_WRITE_CRC_2: begin
            tx <= crc[7:0];
            state <= S_WRITE_CRC_3;
        end
        S_WRITE_CRC_3: begin
            return_send <= S_DATA_RESPONSE;
            state <= S_SEND;
        end
        S_DATA_RESPONSE: begin
            return_ff <= S_DATA_RESPONSE_1;
            state <= S_FF;
        end
        S_DATA_RESPONSE_1: begin
            state <= (timeout) ? S_TIME_ERROR : S_DATA_RESPONSE_2;
        end
        S_DATA_RESPONSE_2: begin
            state <= (rx==8'hff) ? S_DATA_RESPONSE : S_DATA_RESPONSE_3;
        end
        S_DATA_RESPONSE_3: begin
            if(rx[4:0]==5'b00101) state <= S_BUSY_WAIT;
            else if(stream_open) begin
                error <= 8'h05;
                state <= S_REJECT_WAIT;
            end else state <= S_STATUS_ERROR;
        end
        S_BUSY_WAIT: begin
            return_ff <= S_BUSY_WAIT_1;
            state <= S_FF;
        end
        S_BUSY_WAIT_1: begin
            state <= (timeout) ? S_TIME_ERROR : S_BUSY_WAIT_2;
        end
        S_BUSY_WAIT_2: begin
            if(rx!=8'hff) state <= S_BUSY_WAIT;
            else if(error!=0) state <= S_FINISH;
            else state <= stream_open ? S_BLOCK_DONE : S_CHECK_STATUS;
        end
        S_BLOCK_DONE: begin
            timing <= 0;
            done <= 1;
            state <= S_IDLE;
        end
        S_STOP_TOKEN: begin
            stream_open <= 0;
            tx <= 8'hfd;
            return_send <= S_STOP_GAP;
            state <= S_SEND;
        end
        S_STOP_GAP: begin
            // Allow one byte for the card to start driving stop-token busy.
            return_ff <= S_BUSY_WAIT;
            state <= S_FF;
        end
        S_REJECT_WAIT: begin
            return_ff <= S_REJECT_READY;
            state <= S_FF;
        end
        S_REJECT_READY: begin
            if(timeout) state <= S_TIME_ERROR;
            else if(rx!=8'hff) state <= S_REJECT_WAIT;
            else begin
                command <= 12;
                argument <= 0;
                stream_open <= 0;
                return_cmd <= S_ABORT_RESPONSE;
                state <= S_CMD;
            end
        end
        S_ABORT_RESPONSE: begin
            // CMD12 returns R1b. Preserve the write error after busy clears.
            state <= S_BUSY_WAIT;
        end
        S_CHECK_STATUS: begin
            command <= 13;
            argument <= 0;
            state <= S_CHECK_STATUS_1;
        end
        S_CHECK_STATUS_1: begin
            return_cmd <= S_CHECK_STATUS_2;
            state <= S_CMD;
        end
        S_CHECK_STATUS_2: begin
            state <= (response!=0) ? S_STATUS_ERROR : S_CHECK_STATUS_3;
        end
        S_CHECK_STATUS_3: begin
            return_ff <= S_CHECK_STATUS_4;
            state <= S_FF;
        end
        S_CHECK_STATUS_4: begin
            state <= (rx!=0) ? S_STATUS_ERROR : S_CHECK_STATUS_5;
        end
        S_CHECK_STATUS_5: begin
            state <= S_FINISH;
        end
        // Apply power-up clocks and negotiate block addressing.
        S_INITIALIZE: begin
            slow <= 1;
            cs <= 1;
            index <= 0;
            state <= S_INITIALIZE_1;
        end
        S_INITIALIZE_1: begin
            state <= (elapsed>=CLK_HZ/500) ? S_POWER_CLOCKS : S_INITIALIZE_1;
        end
        S_POWER_CLOCKS: begin
            return_ff <= S_POWER_CLOCKS_1;
            state <= S_FF;
        end
        S_POWER_CLOCKS_1: begin
            index <= index+1'b1;
            state <= (index<9) ? S_POWER_CLOCKS : S_POWER_CLOCKS_2;
        end
        S_POWER_CLOCKS_2: begin
            cs <= 0;
            command <= 0;
            argument <= 0;
            state <= S_POWER_CLOCKS_3;
        end
        S_POWER_CLOCKS_3: begin
            return_cmd <= S_POWER_CLOCKS_4;
            state <= S_CMD;
        end
        S_POWER_CLOCKS_4: begin
            state <= (response!=1) ? S_NO_CARD : S_POWER_CLOCKS_5;
        end
        S_POWER_CLOCKS_5: begin
            command <= 8;
            argument <= 32'h1aa;
            state <= S_POWER_CLOCKS_6;
        end
        S_POWER_CLOCKS_6: begin
            return_cmd <= S_POWER_CLOCKS_7;
            state <= S_CMD;
        end
        S_POWER_CLOCKS_7: begin
            state <= (response!=1) ? S_UNSUPPORTED : S_POWER_CLOCKS_8;
        end
        S_POWER_CLOCKS_8: begin
            return_extra <= S_POWER_CLOCKS_9;
            state <= S_EXTRA;
        end
        S_POWER_CLOCKS_9: begin
            state <= (ext[11:0]!=12'h1aa) ? S_UNSUPPORTED : S_INIT_LOOP;
        end
        S_INIT_LOOP: begin
            command <= 55;
            argument <= 0;
            state <= S_INIT_LOOP_1;
        end
        S_INIT_LOOP_1: begin
            return_cmd <= S_INIT_LOOP_2;
            state <= S_CMD;
        end
        S_INIT_LOOP_2: begin
            state <= (response!=1) ? S_STATUS_ERROR : S_INIT_LOOP_3;
        end
        S_INIT_LOOP_3: begin
            command <= 41;
            argument <= 32'h40000000;
            state <= S_INIT_LOOP_4;
        end
        S_INIT_LOOP_4: begin
            return_cmd <= S_INIT_LOOP_5;
            state <= S_CMD;
        end
        S_INIT_LOOP_5: begin
            state <= (timeout) ? S_TIME_ERROR : S_INIT_LOOP_6;
        end
        S_INIT_LOOP_6: begin
            state <= (response==1) ? S_INIT_LOOP : S_INIT_LOOP_7;
        end
        S_INIT_LOOP_7: begin
            state <= (response!=0) ? S_UNSUPPORTED : S_INIT_LOOP_8;
        end
        S_INIT_LOOP_8: begin
            command <= 58;
            argument <= 0;
            state <= S_INIT_LOOP_9;
        end
        S_INIT_LOOP_9: begin
            return_cmd <= S_INIT_LOOP_10;
            state <= S_CMD;
        end
        S_INIT_LOOP_10: begin
            state <= (response!=0) ? S_STATUS_ERROR : S_INIT_LOOP_11;
        end
        S_INIT_LOOP_11: begin
            return_extra <= S_INIT_LOOP_12;
            state <= S_EXTRA;
        end
        S_INIT_LOOP_12: begin
            state <= (ext[31:30]!=2'b11) ? S_UNSUPPORTED : S_INIT_LOOP_13;
        end
        S_INIT_LOOP_13: begin
            slow <= 0;
            command <= 9;
            argument <= 0;
            state <= S_INIT_LOOP_14;
        end
        S_INIT_LOOP_14: begin
            return_cmd <= S_INIT_LOOP_15;
            state <= S_CMD;
        end
        S_INIT_LOOP_15: begin
            state <= (response!=0) ? S_STATUS_ERROR : S_INIT_LOOP_16;
        end
        S_INIT_LOOP_16: begin
            return_token <= S_INIT_LOOP_17;
            state <= S_TOKEN;
        end
        S_INIT_LOOP_17: begin
            index <= 0;
            crc <= 0;
            state <= S_CSD_LOOP;
        end
        S_CSD_LOOP: begin
            return_ff <= S_CSD_LOOP_1;
            state <= S_FF;
        end
        S_CSD_LOOP_1: begin
            csd <= {csd[119:0],rx};
            crc <= next16(crc,rx);
            index <= index+1'b1;
            state <= (index<15) ? S_CSD_LOOP : S_CSD_LOOP_2;
        end
        S_CSD_LOOP_2: begin
            return_ff <= S_CSD_LOOP_3;
            state <= S_FF;
        end
        S_CSD_LOOP_3: begin
            state <= (rx!=crc[15:8]) ? S_CRC_ERROR : S_CSD_LOOP_4;
        end
        S_CSD_LOOP_4: begin
            return_ff <= S_CSD_LOOP_5;
            state <= S_FF;
        end
        S_CSD_LOOP_5: begin
            state <= (rx!=crc[7:0]) ? S_CRC_ERROR : S_CSD_LOOP_6;
        end
        S_CSD_LOOP_6: begin
            state <= (csd[127:126]!=1) ? S_UNSUPPORTED : S_CSD_LOOP_7;
        end
        S_CSD_LOOP_7: begin
            state <= (|csd[13:12]) ? S_PROTECTED_CARD : S_CSD_LOOP_8;
        end
        S_CSD_LOOP_8: begin
            last_lba <= {csd[69:48],10'h3ff};
            state <= S_FINISH;
        end
        S_TOKEN: begin
            return_ff <= S_TOKEN_1;
            state <= S_FF;
        end
        S_TOKEN_1: begin
            state <= (timeout) ? S_TIME_ERROR : S_TOKEN_2;
        end
        S_TOKEN_2: begin
            state <= (rx==8'hff) ? S_TOKEN : S_TOKEN_3;
        end
        S_TOKEN_3: begin
            state <= (rx!=8'hfe) ? S_STATUS_ERROR : S_TOKEN_4;
        end
        S_TOKEN_4: begin
            state <= return_token;
        end
        S_EXTRA: begin
            count <= 0;
            state <= S_EXTRA_LOOP;
        end
        S_EXTRA_LOOP: begin
            return_ff <= S_EXTRA_LOOP_1;
            state <= S_FF;
        end
        S_EXTRA_LOOP_1: begin
            ext <= {ext[23:0],rx};
            count <= count+1'b1;
            state <= (count<3) ? S_EXTRA_LOOP : S_EXTRA_LOOP_2;
        end
        S_EXTRA_LOOP_2: begin
            state <= return_extra;
        end
        // Build a full CRC7 command and wait for R1.
        S_CMD: begin
            packet <= {2'b01,command,argument};
            crc7 <= 0;
            count <= 0;
            state <= S_CMD_1;
        end
        S_CMD_1: begin
            return_ff <= S_CMD_LOOP;
            state <= S_FF;
        end
        S_CMD_LOOP: begin
            tx <= packet[39:32];
            crc7 <= next7(crc7,packet[39:32]);
            packet <= {packet[31:0],8'hff};
            state <= S_CMD_LOOP_1;
        end
        S_CMD_LOOP_1: begin
            return_send <= S_CMD_LOOP_2;
            state <= S_SEND;
        end
        S_CMD_LOOP_2: begin
            count <= count+1'b1;
            state <= (count<4) ? S_CMD_LOOP : S_CMD_LOOP_3;
        end
        S_CMD_LOOP_3: begin
            tx <= {crc7,1'b1};
            state <= S_CMD_LOOP_4;
        end
        S_CMD_LOOP_4: begin
            return_send <= S_CMD_LOOP_5;
            state <= S_SEND;
        end
        S_CMD_LOOP_5: begin
            count <= 0;
            if(command==12) begin
                return_ff <= S_RESPONSE_LOOP; // discard CMD12 stuff byte
                state <= S_FF;
            end else state <= S_RESPONSE_LOOP;
        end
        S_RESPONSE_LOOP: begin
            return_ff <= S_RESPONSE_LOOP_1;
            state <= S_FF;
        end
        S_RESPONSE_LOOP_1: begin
            state <= (!rx[7]) ? S_GOT_RESPONSE : S_RESPONSE_LOOP_2;
        end
        S_RESPONSE_LOOP_2: begin
            count <= count+1'b1;
            state <= (count<9) ? S_RESPONSE_LOOP : S_RESPONSE_LOOP_3;
        end
        S_RESPONSE_LOOP_3: begin
            state <= (command==0) ? S_NO_CARD : S_RESPONSE_LOOP_4;
        end
        S_RESPONSE_LOOP_4: begin
            state <= S_TIME_ERROR;
        end
        S_GOT_RESPONSE: begin
            response <= rx;
            state <= return_cmd;
        end
        S_FF: begin
            tx <= 8'hff;
            state <= S_FF_1;
        end
        S_FF_1: begin
            return_send <= S_FF_2;
            state <= S_SEND;
        end
        S_FF_2: begin
            state <= return_ff;
        end
        S_SEND: begin
            launch <= 1;
            state <= S_SEND_1;
        end
        S_SEND_1: begin
            state <= (byte_done) ? S_SEND_2 : S_SEND_1;
        end
        S_SEND_2: begin
            state <= return_send;
        end
        S_NO_CARD: begin
            error <= 8'h01;
            state <= S_FINISH;
        end
        S_UNSUPPORTED: begin
            error <= 8'h02;
            state <= S_FINISH;
        end
        S_PROTECTED_CARD: begin
            error <= 8'h03;
            state <= S_FINISH;
        end
        S_TIME_ERROR: begin
            error <= 8'h04;
            state <= S_FINISH;
        end
        S_STATUS_ERROR: begin
            error <= 8'h05;
            state <= S_FINISH;
        end
        S_CRC_ERROR: begin
            error <= 8'h06;
            state <= S_FINISH;
        end
        S_FINISH: begin
            stream_open <= 0;
            cs <= 1;
            timing <= 0;
            state <= S_FINISH_1;
        end
        S_FINISH_1: begin
            return_ff <= S_FINISH_2;
            state <= S_FF;
        end
        S_FINISH_2: begin
            done <= 1;
            state <= S_IDLE;
        end
        default: state <= S_IDLE;
    endcase
end
endmodule
