`timescale 1ns / 1ps

module tb_csr_encoder;

    // Parameters
    parameter int ROW       = 4;
    parameter int COL       = 4;
    parameter int XLEN      = 8;
    parameter int N_SAMPLES = 10;

    // DUT I/O
    logic                       clk;
    logic                       rst_n;
    logic [XLEN-1:0]            matrix_i     [0:ROW-1][0:COL-1];
    logic                       valid_i;
    logic [XLEN-1:0]            values_o     [0:ROW*COL-1];
    logic [XLEN-1:0]            col_indx_o   [0:ROW*COL-1];
    logic [XLEN-1:0]            row_ptr_o    [0:ROW];
    logic                       valid_o;

    // Clock
    always #5 clk = ~clk;

    // DUT Instance
    csr_encoder #(
        .ROW(ROW),
        .COL(COL),
        .XLEN(XLEN)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .matrix_i(matrix_i),
        .valid_i(valid_i),
        .values_o(values_o),
        .col_indx_o(col_indx_o),
        .row_ptr_o(row_ptr_o),
        .valid_o(valid_o)
    );

    initial begin
        integer sample, row, col, i, j, nnz;
        integer total_passed;
        logic [XLEN-1:0] expected_values [0:ROW*COL-1];
        logic [XLEN-1:0] expected_colidx [0:ROW*COL-1];
        logic [XLEN-1:0] expected_rowptr [0:ROW];
        logic pass;

        clk     = 0;
        rst_n   = 0;
        valid_i = 0;
        total_passed = 0;

        #10;
        rst_n = 1;

        for (sample = 0; sample < N_SAMPLES; sample++) begin
            #10;

            // Generate sparse matrix
            nnz = 0;
            expected_rowptr[0] = 0;

            for (row = 0; row < ROW; row++) begin
                for (col = 0; col < COL; col++) begin
                    if ($urandom_range(0, 99) < 33) begin
                        matrix_i[row][col] = $urandom_range(1, 10);
                        expected_values[nnz] = matrix_i[row][col];
                        expected_colidx[nnz] = col;
                        nnz++;
                    end else begin
                        matrix_i[row][col] = 0;
                    end
                end
                expected_rowptr[row+1] = nnz;
            end

            // Apply input
            @(negedge clk);
            valid_i = 1;
            @(negedge clk);
            valid_i = 0;

            // Wait for valid_o
            wait (valid_o == 1);
            #1;

            // Display matrix
            $display("------------------------------");
            $display("-- Sample %0d - Input Matrix:", sample);
            for (i = 0; i < ROW; i++) begin
                $write("Row %0d: ", i);
                for (j = 0; j < COL; j++) begin
                    $write("%0d ", matrix_i[i][j]);
                end
                $write("\n");
            end

            // Compare outputs
            pass = 1;
            for (i = 0; i < nnz; i++) begin
                if (values_o[i] !== expected_values[i] ||
                    col_indx_o[i] !== expected_colidx[i]) begin
                    pass = 0;
                    // $display("Mismatch at index %0d: value=%0d (expected %0d), col=%0d (expected %0d)",
                    //          i, values_o[i], expected_values[i], col_indx_o[i], expected_colidx[i]);
                end
            end

            for (i = 0; i <= ROW; i++) begin
                if (row_ptr_o[i] !== expected_rowptr[i]) begin
                    pass = 0;
                    // $display("Mismatch in row_ptr[%0d]: got %0d, expected %0d", 
                    //          i, row_ptr_o[i], expected_rowptr[i]);
                end
            end

            if (pass) begin
                // Display results
                $display("\n-- Encoded CSR Output:      ");
                $write("\n   DATA:      ");
                for (i = 0; i < nnz; i++) $write("%0d ", values_o[i]);
                // $display("\n");

                $write("\n   COL_INDEX: ");
                for (i = 0; i < nnz; i++) $write("%0d ", col_indx_o[i]);
                // $display("\n");

                $write("\n   ROW_PTR:   ");
                for (i = 0; i <= ROW; i++) $write("%0d ", row_ptr_o[i]);
                $display("\n");

                $display("Sample %0d PASSED!", sample);
                total_passed++;
            end else begin
                // Display results
                $display("\n-- Error: Output Mismatch      ");
                $write("\n   Expected Data:         ");
                for (i = 0; i < nnz; i++) $write("%0d ", expected_values[i]);
                $write("\n   Obtained Data:         ");
                for (i = 0; i < nnz; i++) $write("%0d ", values_o[i]);
                $write("\n");

                $write("\n   Expected Col Indices:  ");
                for (i = 0; i < nnz; i++) $write("%0d ", expected_colidx[i]);
                $write("\n   Obtained Col Indices:  ");
                for (i = 0; i < nnz; i++) $write("%0d ", col_indx_o[i]);
                $write("\n");

                $write("\n   Expected Row Ptr:      ");
                for (i = 0; i <= ROW; i++) $write("%0d ", expected_rowptr[i]);
                $write("\n   Obtained Row Ptr:      ");
                for (i = 0; i <= ROW; i++) $write("%0d ", row_ptr_o[i]);
                
                $display("\n");

                $display("Sample %0d FAILED!", sample);
            end

            #10;
        end

        $display("\n============================================");
        $display("Test Summary: %0d / %0d samples matched", total_passed, N_SAMPLES);
        if (total_passed == N_SAMPLES)
            $display("TEST STATUS = PASSED.\n");
        else
            $display("TEST STATUS = FAILED. Check details above.\n");
        $display("============================================\n");
        $finish;
    end

endmodule
