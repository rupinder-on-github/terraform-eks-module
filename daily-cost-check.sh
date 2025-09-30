#!/bin/bash
# daily-cost-check.sh
# Automated daily cost analysis for Terraform infrastructure

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATE=$(date '+%Y-%m-%d')
COST_DIR="$SCRIPT_DIR/cost-reports"
INFRACOST_BIN="$HOME/bin/infracost"

# Create cost reports directory
mkdir -p "$COST_DIR"

echo "🔍 Daily Infrastructure Cost Analysis - $DATE"
echo "================================================"

# Function to analyze and save costs
analyze_costs() {
    local config_path="$1"
    local config_name="$2"
    local output_file="$COST_DIR/${config_name}-costs-${DATE}.json"
    local summary_file="$COST_DIR/${config_name}-summary-${DATE}.txt"
    
    if [ -d "$config_path" ]; then
        echo "📊 Analyzing: $config_name"
        
        # Generate JSON report
        cd "$config_path"
        $INFRACOST_BIN breakdown --path=. --format=json --out-file="$output_file"
        
        # Generate human-readable summary
        $INFRACOST_BIN breakdown --path=. > "$summary_file"
        
        # Extract total cost
        total_cost=$(jq -r '.totalMonthlyCost' "$output_file" 2>/dev/null || echo "0")
        daily_cost=$(echo "scale=2; $total_cost / 30" | bc 2>/dev/null || echo "0.00")
        hourly_cost=$(echo "scale=4; $total_cost / 720" | bc 2>/dev/null || echo "0.0000")
        
        echo "  💰 Monthly: \$$total_cost"
        echo "  📅 Daily:   \$$daily_cost"
        echo "  ⏰ Hourly:  \$$hourly_cost"
        echo "  📄 Report:  $output_file"
        echo ""
        
        cd "$SCRIPT_DIR"
    else
        echo "⚠️  Config not found: $config_path"
    fi
}

# Analyze different configurations
analyze_costs "vpc@0.0.1/examples/private-ipv4-cluster" "private-ipv4"
analyze_costs "vpc@0.0.1/examples/ipv6-cluster" "ipv6-cluster"
analyze_costs "vpc@0.0.1/examples/ipv4-cluster" "public-ipv4"

# Generate daily summary
echo "📈 Daily Cost Summary - $DATE" > "$COST_DIR/daily-summary-${DATE}.txt"
echo "================================" >> "$COST_DIR/daily-summary-${DATE}.txt"
echo "" >> "$COST_DIR/daily-summary-${DATE}.txt"

for config in private-ipv4 ipv6-cluster public-ipv4; do
    if [ -f "$COST_DIR/${config}-costs-${DATE}.json" ]; then
        total=$(jq -r '.totalMonthlyCost' "$COST_DIR/${config}-costs-${DATE}.json" 2>/dev/null || echo "0")
        daily=$(echo "scale=2; $total / 30" | bc 2>/dev/null || echo "0.00")
        echo "$config: \$$daily/day (\$$total/month)" >> "$COST_DIR/daily-summary-${DATE}.txt"
    fi
done

echo ""
echo "✅ Daily cost analysis complete!"
echo "📁 Reports saved to: $COST_DIR"
echo ""
echo "🔄 To run daily automatically, add to crontab:"
echo "0 9 * * * $SCRIPT_DIR/daily-cost-check.sh"
