#!/usr/bin/env bash
# Terraform graph commands - Linux / macOS / Git Bash
# Run from the graph-demo folder after: terraform init
# Needs Graphviz for the PNG step:
#   Ubuntu/Debian: sudo apt install graphviz
#   macOS:         brew install graphviz

set -e

# 1. Print the graph (DOT format) to the screen
terraform graph

# 2. Save it to a file
terraform graph > graph.dot

# 3. Look at the first few lines (should start with: digraph {)
head -5 graph.dot

# 4. Render it as an image
dot -Tpng graph.dot -o graph.png
echo "Created graph.png"

# Optional: the full graph, including providers and internal nodes
terraform graph -type=plan > graph-full.dot
dot -Tpng graph-full.dot -o graph-full.png

# Optional: the destroy graph (edges are reversed)
terraform graph -type=plan-destroy > graph-destroy.dot
dot -Tpng graph-destroy.dot -o graph-destroy.png
