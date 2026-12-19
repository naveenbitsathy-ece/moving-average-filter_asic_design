
# ============================================================
# ASIC REPORT COLLECTION SCRIPT
# Design : moving_average
# Technology : 90nm
# Tool : Cadence Innovus 21.15
# ============================================================

puts "\n========== STARTING REPORT COLLECTION =========="

# Create report directories
file mkdir report/area
file mkdir report/power
file mkdir report/timing


# ============================================================
# 1. AREA REPORTS
# ============================================================

puts "\n========== AREA REPORTS =========="

report_area -detail \
    -out_file report/area/moving_average_area_detail.rpt

report_area \
    -out_file report/area/moving_average_area.rpt

reportGateCount -stdCellOnly \
    -outfile report/area/moving_average_gate_count.rpt

summaryReport -noHtml \
    -outfile report/area/moving_average_summary.rpt

# Standard-cell breakdown
set cells [dbGet top.insts.cell.name]

set f [open report/area/moving_average_cell_breakdown.rpt w]
puts $f "Cell Type\tCount"

foreach c [lsort -unique $cells] {
    set n [llength [lsearch -all -exact $cells $c]]
    puts $f "$c\t$n"
}

close $f


# ============================================================
# 2. POWER REPORTS
# ============================================================

puts "\n========== POWER REPORTS =========="

# Clock report
report_clocks > report/power/moving_average_clock_report.txt

# Vectorless power configuration
set_power_analysis_mode \
    -method dynamic_vectorless \
    -default_frequency 100

set_default_switching_activity -period 10

# Dynamic and total power
report_power \
    -outfile report/power/moving_average_vectorless_power.rpt

# Leakage power
report_power -leakage \
    -outfile report/power/moving_average_leakage.rpt


# ============================================================
# 3. TIMING REPORTS
# ============================================================

puts "\n========== TIMING REPORT GENERATION STARTED =========="

# ------------------------------------------------------------
# 1. PRE-CTS SETUP
# ------------------------------------------------------------

puts "\nGenerating Pre-CTS Setup Report..."

redirect report/timing/Pre-CTS_setup_timing_report.txt {
    timeDesign -preCTS -pathreports -slackReports \
        -numPaths 50 \
        -prefix preCTS_setup \
        -outDir report/timing
}


# ------------------------------------------------------------
# 2. PRE-CTS HOLD
# ------------------------------------------------------------

puts "\nGenerating Pre-CTS Hold Report..."

redirect report/timing/pre-CTS_hold_timing_report.txt {
    timeDesign -preCTS -hold -pathreports -slackReports \
        -numPaths 50 \
        -prefix preCTS_hold \
        -outDir report/timing
}


# ------------------------------------------------------------
# 3. POST-CTS SETUP
# ------------------------------------------------------------

puts "\nGenerating Post-CTS Setup Report..."

redirect report/timing/Post-CTS_setup_timing_report.txt {
    timeDesign -postCTS -pathreports -slackReports \
        -numPaths 50 \
        -prefix postCTS_setup \
        -outDir report/timing
}


# ------------------------------------------------------------
# 4. POST-CTS HOLD
# ------------------------------------------------------------

puts "\nGenerating Post-CTS Hold Report..."

redirect report/timing/Post-CTS_Hold_timing_report.txt {
    timeDesign -postCTS -hold -pathreports -slackReports \
        -numPaths 50 \
        -prefix postCTS_hold \
        -outDir report/timing
}


# ------------------------------------------------------------
# 5. POST-ROUTE SETUP
# ------------------------------------------------------------

puts "\nGenerating Post-Route Setup Report..."

redirect report/timing/post_route_setup_timing_report.txt {
    timeDesign -postRoute -pathreports -drvReports -slackReports \
        -numPaths 50 \
        -prefix postRoute_setup \
        -outDir report/timing
}


# ------------------------------------------------------------
# 6. POST-ROUTE HOLD
# ------------------------------------------------------------

puts "\nGenerating Post-Route Hold Report..."

redirect report/timing/post_route_hold_timing_report.txt {
    timeDesign -postRoute -hold -pathreports -slackReports \
        -numPaths 50 \
        -prefix postRoute_hold \
        -outDir report/timing
}


puts "\n========== TIMING REPORT GENERATION COMPLETED =========="


# ============================================================
# 4. CONVERT GZ FILES INTO TXT FILES
# ============================================================

puts "\n========== CONVERTING GZ REPORTS TO TXT =========="

set gz_files [glob -nocomplain report/timing/*.gz]

if {[llength $gz_files] == 0} {
    puts "No compressed timing reports found."
}

foreach gz_file $gz_files {

    set txt_file "[file rootname $gz_file].txt"

    puts "\nConverting: $gz_file"

    set conversion_ok 0

    if {[catch {
        exec gzip -dc $gz_file > $txt_file
    } error_message]} {

        puts "ERROR: Conversion failed for $gz_file"
        puts "Reason: $error_message"

        # Remove incomplete output, if any
        if {[file exists $txt_file]} {
            file delete -force $txt_file
        }

    } else {

        # Delete original only after successful conversion
        file delete -force $gz_file

        puts "Created: $txt_file"
        set conversion_ok 1
    }
}

puts "\n========== GZ TO TXT CONVERSION COMPLETED =========="


# ============================================================
# 5. COMPLETION
# ============================================================

puts "\n========== REPORT COLLECTION COMPLETED =========="

puts "Area reports   : report/area/"
puts "Power reports  : report/power/"
puts "Timing reports : report/timing/"
puts "Timing format  : TXT files"
