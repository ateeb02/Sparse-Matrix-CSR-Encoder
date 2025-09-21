//============================================================
// Module: csr_encoder
// Description: CSR Matrix Encoder
// Author: Ateeb Tahir
// Date: 09-16-25
//============================================================

`timescale 1ns / 1ps

module csr_encoder #(
    // Parameter declarations
    parameter int ROW		= 4,
	parameter int COL		= 4,
	parameter int XLEN		= 8
)(
    input   logic       		clk,
    input   logic 				rst_n,

    output  logic 	[XLEN-1:0] 	values_o					[0:ROW*COL-1],
    output  logic 	[XLEN-1:0] 	col_indx_o					[0:ROW*COL-1],
    output  logic 	[XLEN-1:0] 	row_ptr_o					[0:ROW],
	output  logic 				valid_o,

	input	logic	[XLEN-1:0]	matrix_i					[0:ROW-1][0:COL-1],  // 4x4 matrix, each element is 8-bit
	input   logic 				valid_i

);

    //============================================================
    // Internal signal declarations
    logic 			[XLEN-1:0]	values						[0:ROW*COL-1];
	logic 			[XLEN-1:0]	col_indx					[0:ROW*COL-1];
	logic 			[XLEN-1:0]	row_ptr						[0:ROW];

	logic 			[7:0]		value_counter;

/*

	0 0 4 0
	0 2 0 1
	0 0 8 0
	0 0 0 5

values 		= [4, 2, 1, 8, 5]
col_indx 	= [2, 1, 3, 2, 3] 
row_ptr   = [0, 1, 3, 4, 5] 

*/

    //============================================================
    // Combinational matrix iterator machine

	always_comb begin : matrix_iterator
		int row;
		int col;
      	int temp_counter;

		temp_counter = 0;
      	row_ptr[0] = 0;																				// 	Hardcoding 1st index to be zero
			
		for (row = 0; row < ROW; row++) begin								// 	-- Index each row    --
			for (col = 0; col < COL; col++) begin							//	 	-- Index each column --
				if (matrix_i[row][col] != 0) begin							//			Check if matrix element is non zero
					values[temp_counter] 	= matrix_i[row][col];			//			 	Store every non-zero value in values
					col_indx[temp_counter]	= col;							//			 	Store column index of each non zero element
					temp_counter++;											//			 	Increment the non-zero value counter
				end
			end
			row_ptr[row+1] = temp_counter;									//		Storing current counter as row pointer
		end
		value_counter = temp_counter;

	end


	//============================================================
	// Sequential logic

	always_ff @(posedge clk) begin
		int i;
		// Reset logic
		if (!rst_n) begin
			valid_o 				<= 0;

			for (i = 0; i < ROW*COL; i++) begin
				values_o[i] 		<= 0;
				col_indx_o[i] 		<= 0;
			end

			for (int i = 0; i <= ROW; i++) begin
				row_ptr_o[i] 		<= 0;
			end

		// Main logic
		end else begin
			if (valid_i) begin
				for (i = 0; i < value_counter; i++) begin
					values_o[i] 	<= values[i];
					col_indx_o[i] 	<= col_indx[i];
				end

				for (i = 0; i < ROW + 1; i++) begin
					row_ptr_o[i] 	<= row_ptr[i];
				end

				valid_o 			<= 1;
			end else begin
				valid_o 			<= 0;
			end
		end
	end

endmodule

////////////////////////////////////////////////////////////////////////////// EOF