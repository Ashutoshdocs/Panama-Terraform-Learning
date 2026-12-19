# Terraform graph commands - Windows PowerShell
# Run from the graph-demo folder after: terraform init
# Needs Graphviz for the PNG step:  winget install graphviz

# 1. Print the graph (DOT format) to the screen
terraform graph

# 2. Save it to a file.
#    -Encoding ascii matters: Windows PowerShell 5.1 writes UTF-16 by default,
#    and Graphviz (dot) can't read UTF-16 files.
terraform graph | Out-File graph.dot -Encoding ascii

# 3. Check the file exists and has content
Get-Item graph.dot

# 4. Look at the first few lines (should start with: digraph {)
Get-Content graph.dot -First 5

# 5. Render it as an image
dot -Tpng graph.dot -o graph.png

# 6. Open the image
Invoke-Item graph.png

# Optional: the full graph, including providers and internal nodes
terraform graph -type=plan | Out-File graph-full.dot -Encoding ascii
dot -Tpng graph-full.dot -o graph-full.png

# Optional: the destroy graph (edges are reversed)
terraform graph -type=plan-destroy | Out-File graph-destroy.dot -Encoding ascii
dot -Tpng graph-destroy.dot -o graph-destroy.png
