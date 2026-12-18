`timescale 1ns/1ps

module czt_trigger_1khz (
    input wire clk,
    input wire resetn,
    (* X_INTERFACE_IGNORE = "true" *)
    output reg trigger_out
);
    // 150 MHz / (2 * 75,000) = 1 kHz.
    localparam [16:0] HALF_PERIOD_LAST = 17'd74999;
    reg [16:0] count;

    always @(posedge clk) begin
        if (!resetn) begin
            count <= 0;
            trigger_out <= 0;
        end else if (count == HALF_PERIOD_LAST) begin
            count <= 0;
            trigger_out <= ~trigger_out;
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule
