`include "./comparator/comparator.v"
`include "./counter/counter.v"
`include "./srff/srff.v"
`include "./img_eeprom/img_eeprom.v"
`timescale 1ns/100ps

module tb_vga;
  reg clk;  // Clock signal
  reg rst;  // Reset signal
  wire [10:0] Hcount;  // Counter output
  wire HReset;
  wire [9:0] Vcount;  // Counter output
  wire VReset;

  wire match1055;
  wire match799;
  wire match840;
  wire match968;

  wire match599;
  wire match600;
  wire match604;
  wire match627;

  wire isDrawingPixels;
  wire isDrawingLines;
  wire isHSyncing;
  wire isVSyncing;
  wire hSyncPulse;
  wire vSyncPulse;

  wire [23:0] pixel;
  wire [7:0] red;
  wire [7:0] green;
  wire [7:0] blue;

  // Instantiate the counter module
  HCounter counter_inst (
    .clk(clk),
    .rst(rst),
    .count(Hcount),
    .int_reset(HReset)
  );

  // Horizontal sync logic
  // A flip flop answers one tick after its comparator, so drawing is on from tick 0 to 799.
  // The pixel comes out of the storage another tick later, together with the sync pulse.
  Comparator11 comparator1055_inst (
    .input_value(Hcount),
    .loaded_value(11'd1055), // Last tick of the line
    .match(match1055)
  );

  Comparator11 comparator799_inst (
    .input_value(Hcount),
    .loaded_value(11'd799), // Last tick with a pixel
    .match(match799)
  );

  Comparator11 comparator840_inst (
    .input_value(Hcount),
    .loaded_value(11'd840), // HSync start value
    .match(match840)
  );

  Comparator11 comparator968_inst (
    .input_value(Hcount),
    .loaded_value(11'd968), // HSync end value
    .match(match968)
  );

  SRFlipFlopDef1 isDrawing_srff_inst ( // default 1 sr flipflop
    .S(match1055),
    .R(match799),
    .clk(clk),
    .Q(isDrawingPixels)
  );

  SRFlipFlopDef0 isHSyncing_srff_inst ( // default 0 sr flip flop
    .S(match840),
    .R(match968),
    .clk(clk),
    .Q(isHSyncing)
  );
  
  // Vertical timings
  VCounter vcounter_inst (
    .clk(HReset), // counting number of horizontal sync pulses
    .rst(rst),
    .count(Vcount),
    .int_reset(VReset)
  );

  // Vertical sync logic
  Comparator10 comparator599_inst (
    .input_value(Vcount),
    .loaded_value(10'd599), // Last line with pixels
    .match(match599)
  );

  Comparator10 comparator600_inst (
    .input_value(Vcount),
    .loaded_value(10'd600), // Last line before VSync
    .match(match600)
  );

  Comparator10 comparator604_inst (
    .input_value(Vcount),
    .loaded_value(10'd604), // Last line of VSync
    .match(match604)
  );

  Comparator10 comparator627_inst (
    .input_value(Vcount),
    .loaded_value(10'd627), // Last line of the frame
    .match(match627)
  );

  // Like the line counter, these only move when a line has ended
  SRFlipFlopDef1 isDrawingLines_srff_inst ( // default 1 sr flipflop
    .S(match627),
    .R(match599),
    .clk(HReset),
    .Q(isDrawingLines)
  );

  SRFlipFlopDef0 isVSyncing_srff_inst ( // default 0 sr flip flop
    .S(match600),
    .R(match604),
    .clk(HReset),
    .Q(isVSyncing)
  );

  assign hSyncPulse = isHSyncing; // active high, as 800x600 at 60 Hz wants it
  assign vSyncPulse = isVSyncing; // active high too

  // get pixel data from dump
  imgStorage imgStorage_inst (
    .clk(clk),
    .rst(rst),
    .HDraw(isDrawingPixels),
    .VDraw(isDrawingLines),
    .data(pixel)
  );

  // get rgb data from pixel
  assign red = pixel[23:16];
  assign green = pixel[15:8];
  assign blue = pixel[7:0];

  // Clock generation for a 40 MHz clock
  initial begin
    clk = 0;
    forever #12.5 clk = ~clk;  // Toggle the clock every 12.5 ns (40 MHz)
  end

  // Initial block
  initial begin
    $dumpfile("dump.vcd");  // Specify the dumpfile name
    $dumpvars(1);  // Dump all variables
    $monitor("Time=%0t, Count=%d", $time, Hcount); // Monitor the counter value
    // Initialize reset and deassert after a short delay
    rst = 1;
    #10 rst = 0;

    // Run the simulation for sufficient time
    // single line
    // #26400 $finish;
    // double line (vertical match action)
    // #52800 $finish;
    // whole frame, 1056 x 628 ticks of 25 ns [~0.0166 second (~60hz)]
    #16579200 $finish;
  end
endmodule