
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

# ============================================================
# 2. POWER REPORTS
# ============================================================

puts "\n========== POWER REPORTS =========="

# Save clock information in power folder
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

puts "\n========== TIMING REPORTS =========="

# Copy existing readable timing reports only
foreach f [glob -nocomplain timingReports/*.rpt timingReports/*.txt] {
    file copy -force $f report/timing/
}

# Clock report
report_clocks > report/timing/moving_average_clock_report.rpt

# Fresh post-route timing analysis
timeDesign -postRoute -pathReports -drvReports -slackReports \
    -numPaths 50 \
    -prefix moving_average_postRoute \
    -outDir report/timing


# ============================================================
# COMPLETION
# ============================================================

puts "\n========== REPORT COLLECTION COMPLETED =========="
puts "Area reports   : report/area/"
puts "Power reports  : report/power/"
puts "Timing reports : report/timing/"

