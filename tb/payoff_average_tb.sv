`timescale 1ns/1ps
module payoff_average_tb;
    bit clk, reset, valid;
    logic [31:0] payoff, average, expected;
    logic done;
    always #5 clk=~clk;
    payoff_average dut(clk,reset,valid,payoff,done,average);
    longint unsigned sum;
    int count, edge_no, due=-1, checked;
    task automatic drive(input bit rst,v,input logic [31:0] data);
        @(negedge clk);
        reset=rst; valid=v; payoff=data;
        @(posedge clk);
        edge_no++;
        if (reset) begin sum=0; count=0; due=-1; end
        else if(valid) begin
            sum+=64'(data); count++;
            if(count==30000) begin
                expected=32'(sum/30000); due=edge_no+47;
                count=0; sum=0;
            end
        end
        #1;
        if(done !== (edge_no==due)) $fatal(1,"valid mismatch edge %0d",edge_no);
        if(done) begin
            if(average !== expected) $fatal(1,"expected %h got %h",expected,average);
            checked++;
        end
    endtask
    initial begin
        drive(1,0,0);
        repeat(19) drive(0,1,123);
        drive(1,1,999);
        repeat(30000) drive(0,1,123);
        repeat(5) drive(0,1,111);
        drive(1,0,0); // abort division and partial next batch
        for(int batch=0;batch<5;batch++)
            for(int i=0;i<30000;i++) begin
                if(batch==4 && i%11==0) drive(0,0,'1);
                case(batch)
                    0: drive(0,1,0);
                    1: drive(0,1,'1);
                    2: drive(0,1,i==29999 ? 29999 : 0);
                    3: drive(0,1,i==29999 ? 30000 : 0);
                    4: drive(0,1,$urandom);
                endcase
            end
        repeat(50) drive(0,0,0);
        if(checked!=5) $fatal;
        $display("PASS: 5 batches, 150000 checked input samples"); $finish;
    end
endmodule
