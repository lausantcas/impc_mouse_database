
library(shiny)
library(ggplot2)
library(tidyr)

setwd("/Users/gabby/Desktop/data cleaning /group project/Group11")
data <- read.csv("analysis_table_R(in).csv")

#Data preparation
plot_data <- data
plot_data$gene_symbol[plot_data$gene_symbol == "\\N"] <- NA
plot_data$allele_symbol[plot_data$allele_symbol == "\\N"] <- NA

#See if any P values are 0 - since there are need to convert as log-10(0) will say Inf instead of result
#replace 0 values with very small positive number 

plot_data$pvalue <- as.numeric(plot_data$pvalue)

sum(data$pvalue == 0)

plot_data <- plot_data[!is.na(plot_data$pvalue), ]

plot_data$pvalue <- pmax(plot_data$pvalue, 1e-300)

plot_data$neglogp <- -log10(plot_data$pvalue)

#make label that combines gene and allele symbol and if no allele then 
#only gene symbol
plot_data$genotype <- ifelse(
  is.na(plot_data$allele_symbol),
  plot_data$gene_symbol,
  paste(plot_data$gene_symbol, plot_data$allele_symbol, sep = " | "))

# colour code values- significant phenotypes red and non significant blue
plot_data$significance <- ifelse(
  plot_data$pvalue < 0.05,
  "Significant (p<0.05)",
  "Not significant (p>=0.05)")

sum(is.na(plot_data$pvalue))
 
#get the unique genotypes
genotypes <- unique(plot_data$genotype)
head(genotypes)
length(genotypes)
sum(duplicated(genotypes))

#check duplicate combinations
phenotypes <- unique(plot_data$parameter_name)
length(phenotypes)

# see how many duplicate genotype and phenotype combinations 
sum(duplicated(plot_data[c("genotype", "parameter_name")]))



#use tidyr

#makes sure strongest association is selected (highest -log10 p value)
#to not compare genotypes on missing info only phenotypes tested on 20 genotypes were retained - 96% entries missing
heatmap_data <- aggregate(
  neglogp ~ genotype + parameter_name,
  data = plot_data,
  FUN = max)
# data arranged for heatmap
heatmap_data_wide <- tidyr::pivot_wider(
  heatmap_data,
  names_from = parameter_name,
  values_from = neglogp)
#see how many NA
sum(is.na(heatmap_data_wide))

#classifies significance based on equivalent -log10 (0.05) threshold
heatmap_data$significance <- ifelse(
  heatmap_data$neglogp > -log10(0.05),
  "Significant (p<0.05)",
  "Not significant (p>=0.05)")

#convert into matrix

heatmap_matrix <- as.matrix(
  heatmap_data_wide[, -1])
rownames(heatmap_matrix) <- heatmap_data_wide$genotype
class(heatmap_matrix)
sum(is.na(heatmap_matrix))

#filter out genotypes so not comparing to missing information.

min_genotypes_per_phenotype <- 20
min_phenotypes_per_genotype <- 10
results_per_phenotype <- colSums(!is.na(heatmap_matrix))
cluster_matrix <- heatmap_matrix[, results_per_phenotype >= min_genotypes_per_phenotype,drop=FALSE]
results_per_genotype <- rowSums(!is.na(cluster_matrix))
cluster_matrix <- cluster_matrix[results_per_genotype >= min_phenotypes_per_genotype,, drop = FALSE]
dim(cluster_matrix)

#CLUSTERING

# cap -log10(p) at 10 for clustering to reduce their influence on clustering 
#replace missing valyes with 0  so untested phenotype has no association 

# Cap strong associations and replace missing values with 0
cluster_matrix[cluster_matrix > 5] <- 5
cluster_matrix[is.na(cluster_matrix)] <- 0

# Reduce influence of large values
cluster_matrix <- sqrt(cluster_matrix)

# Remove genotypes with no signal
cluster_matrix <- cluster_matrix[
  rowSums(cluster_matrix) > 0, , drop = FALSE]

# Normalise genotype profiles
cluster_norm <- cluster_matrix / sqrt(rowSums(cluster_matrix^2))

# Calculate distances and Hierachical clustering using Wards method
genotype_distance <- dist(cluster_norm)
genotype_clusters <- hclust(genotype_distance, method = "ward.D2")

# PCA
pca <- prcomp(cluster_norm)

# Percentage of variance
var_exp <- round(100 * pca$sdev^2 / sum(pca$sdev^2), 1)

# PCA results as a dataframe
pca_data <- as.data.frame(pca$x[, 1:2])
pca_data$genotype <- rownames(pca_data)

#overview tab with a significant phenotype summary
#show what knockouts have highest numb. of significant phenotypes

# Count significant phenotypes for each genotype
significant_counts <- aggregate(
  significance ~ genotype,
  data = heatmap_data,
  FUN = function(x) sum(x == "Significant (p<0.05)"))

# Sort from highest to lowest
significant_counts <- significant_counts[order(significant_counts$significance, decreasing = TRUE),]

names(significant_counts)[2] <- "significant_count"

#switch from log to normal p value
heatmap_data$pvalue <- 10^(-heatmap_data$neglogp)



# Define UI for application 
ui <- fluidPage(

    # Application title
    titlePanel("Gene knockout Data Visualisation"),

    # Sidebar with a slider input for number of bins 
    sidebarLayout(
      
      sidebarPanel(
        
        selectizeInput(
          inputId = "genotype",
          label = "Select a knockout genotype:",
          choices = NULL,
          options = list(
            placeholder = "Start typing genotype here",
            maxOptions = 100)),
        
        selectizeInput(
          inputId = "phenotype",
          label = "Select a phenotype:",
          choices = phenotypes,
          options = list(
            placeholder = "Start typing phenotype here",
            maxOptions = 100)),
        
        sliderInput(
          inputId = "topN",
          label = "Number of results to show:",
          min = 5, max = 200, value = 20, step = 5),
        
        sliderInput(
          inputId = "k",
          label = "Number of clusters",
          min = 2, max = 10, value = 5),
        
        # NEW HEATMAP SLIDERS
        sliderInput(
          inputId = "heatmapRows",
          label = "Genotypes per cluster:",
          min = 3, max = 20, value = 5),
        
        sliderInput(
          inputId = "heatmapCols",
          label = "Number of phenotypes:",
          min = 5, max = 20, value = 20, step = 5)),
      
      mainPanel(
        width = 10,
        
        tabsetPanel(
          tabPanel("By genotype", uiOutput("genotypePlotUI")),
          
          tabPanel("By phenotype", uiOutput("phenotypePlotUI")),
          
          tabPanel(
            "Clusters",
            plotOutput("clusterPlot", height = "600px"),
            h4("Genotypes assigned to each cluster"),
            tableOutput("clusterTable")),
          
          tabPanel(
            "Gene Heatmap",
            h4("Gene clustering heatmap"),
            plotOutput("clusterHeatmap", height = "800px", width = "100%")),
          
          tabPanel("Dataset Overview", uiOutput("overviewPlotUI"))
        
        )
      )
    )
)
  
    

# Define server logic 

server <- function(input, output,session) {
  
  updateSelectizeInput(
    session,
    inputId = "genotype",
    choices = genotypes,
    selected = genotypes[1],
    server = TRUE)
  
# Colours for significant and non-significant results
sig_colours <- c(
  "Significant (p<0.05)" = "red",
   "Not significant (p>=0.05)" = "blue")
  
# Adjust graph height depending on number of results
  output$genotypePlotUI <- renderUI({
    plotOutput(
      "genotypePlot",
      height = paste0(max(600, input$topN * 20), "px"))
  })
  
  output$phenotypePlotUI <- renderUI({
    plotOutput(
      "phenotypePlot",
      height = paste0(max(600, input$topN * 20), "px"))
  }) 
  
  output$overviewPlotUI <- renderUI({
    plotOutput(
      "overviewPlot",
      height = paste0(max(600, input$topN * 20), "px"))
  })
  
  
#make plot for specific genotype  

output$genotypePlot <- renderPlot({
   req(input$genotype)
    
selected_data <- heatmap_data[heatmap_data$genotype == input$genotype,]
      
      req(nrow(selected_data) > 0)
      selected_data <- selected_data[
        order(selected_data$neglogp, decreasing = TRUE),]
      selected_data <- head(selected_data, input$topN)
      
# making the genotype graph
ggplot(selected_data,
     aes(x = neglogp,
      y= reorder(parameter_name, neglogp))) +
      geom_point(aes(colour = significance),size=3)+
      scale_color_manual(values = sig_colours
        )+
      geom_vline(
        xintercept= -log10(0.05),linetype = "dashed"
      )+
      labs(
        title = paste("Phenotypes for", input$genotype),
        x= "-log10(adjusted p-value)",
        y="Phenotype",
    colour = "Significance")+
      theme_minimal()+
      theme(
        legend.title = element_text(size = 14),
        legend.text = element_text(size = 12),
        legend.key.size = unit(1.2, "cm"),
        axis.text.y = element_text(size = 12),
        axis.title.y = element_text(size = 14)
      )
    
})
      
#Plot for specific phenotype
      
output$phenotypePlot <- renderPlot({req(input$phenotype)
        
# Select data for the chosen phenotype
selected_phenotype_data <- heatmap_data[heatmap_data$parameter_name == input$phenotype,]
req(nrow(selected_phenotype_data) > 0)
      
selected_phenotype_data <- selected_phenotype_data[order(selected_phenotype_data$neglogp, decreasing = TRUE), ]
selected_phenotype_data <- head(selected_phenotype_data, input$topN)

        
# Making the graph
ggplot(selected_phenotype_data,
    aes(x = neglogp,
        y = reorder(genotype, neglogp))) +
        geom_point(aes(colour = significance),size = 3) +
          scale_color_manual(values = sig_colours
          ) +
          geom_vline(
            xintercept = -log10(0.05),
            linetype = "dashed"
          ) +
          labs(
            title = paste("Knockout genotypes for", input$phenotype),
            x = "-log10(adjusted p-value)",
            y = "Knockout genotype",
        colour = "Significance"
          ) +
          theme_minimal() +
          theme(
            legend.title = element_text(size = 14),
            legend.text = element_text(size = 12),
            axis.text.y = element_text(size = 10),
            axis.title.y = element_text(size = 14)
          )
        })
      
#plot of clusters of similar genotypes

# Assign genotypes to clusters
cluster_assignments <- reactive({
    
cluster <- cutree(genotype_clusters, k = input$k)
    
data.frame(
      Genotype = names(cluster),
      Cluster = paste("Cluster", cluster)
    )
  })
  
  
# Display cluster table
output$clusterTable <- renderTable({cluster_assignments()}, striped = TRUE, bordered = TRUE)
  
  
#PCA scatter plot
  
output$clusterPlot <- renderPlot({plot_clusters <- pca_data
    
plot_clusters$cluster <- factor(cluster_assignments()$Cluster)
    
ggplot(plot_clusters, aes(x = PC1, y = PC2, colour = cluster)) +
      geom_point(size = 2, alpha = 0.7) +
      labs(
        title = "Clusters of genotypes with similar phenotype scores",
        subtitle = "Each colour shows a different cluster",
        x = paste0("PC1 (", var_exp[1], "% of variance)"),
        y = paste0("PC2 (", var_exp[2], "% of variance)"),
        colour = "Cluster"
      ) +
      theme_minimal()
    
  })
  
  
#Heatmap showing clsuters
  
output$clusterHeatmap <- renderPlot({
    
# Get cluster assignments
cluster <- cutree(genotype_clusters, k = input$k)
    
# Order genotypes by hierarchical clustering
genotype_order <- rownames(cluster_matrix)[genotype_clusters$order]
    
# 5 genotypes from each cluster are selected
selected_genotypes <- unlist(lapply(seq_len(input$k), function(i) {
members <- genotype_order[cluster[genotype_order] == i]
        
head(members, input$heatmapRows)
        
      })
    )
    
# Select 10 phenotypes with highest variability
phenotype_variance <- apply(cluster_matrix, 2, var)
    
selected_phenotypes <- names(sort(phenotype_variance, decreasing = TRUE))[1:min(input$heatmapCols, ncol(cluster_matrix))]
    
# Create all genotype and phenotype combinations
heatmap_plot_data <- expand.grid(genotype = selected_genotypes,parameter_name = selected_phenotypes)
    
# Add the p-values
heatmap_plot_data <- merge(heatmap_plot_data, heatmap_data[, c("genotype", "parameter_name", "pvalue")],
      by = c("genotype", "parameter_name"),
      all.x = TRUE,
      sort = FALSE)
    
# Add cluster information
heatmap_plot_data$Cluster <- factor(paste("Cluster", cluster[heatmap_plot_data$genotype]),
      levels = paste("Cluster", seq_len(input$k)))
    
# Format p-values for boxes
heatmap_plot_data$label <- ifelse(is.na(heatmap_plot_data$pvalue),"",
      formatC(
        heatmap_plot_data$pvalue,
        format = "e",
        digits = 1) )
    
# Order genotypes and phenotypes
heatmap_plot_data$genotype <- factor(heatmap_plot_data$genotype,levels = rev(selected_genotypes))
    
heatmap_plot_data$parameter_name <- factor(heatmap_plot_data$parameter_name,levels = selected_phenotypes)
    
# Make heatmap
ggplot( heatmap_plot_data,
      aes(
        x = parameter_name,
        y = genotype,
        fill = pvalue
      )
    ) +
geom_tile(colour = "white") +
      
# Show p-values inside boxes
geom_text(aes(label = label),size = 2.5,check_overlap = TRUE ) +
      
scale_fill_gradient(
    low = "#F6DCE8",
    high = "#B4779A",
    limits = c(0, 1),
    na.value = "#F0f0f0",
    name = "p-value") +
      
#Separate clusters
facet_grid(Cluster ~ .,
        scales = "free_y",
        space = "free_y") +
      
labs(
  title = "Gene Clustering Based on Phenotype P-values",
  x = "Phenotype",
  y = "Knockout genotype") +
      
theme_minimal() +
      
theme(axis.text.x = element_text(
          angle = 90,
          hjust = 1,
          size = 7),
      axis.text.y = element_text(size = 8),
       plot.title = element_text(
        face = "bold",
         size = 14
        )
      )
    
  })
  
  
  
#extra plot for overall overview 
      
output$overviewPlot <- renderPlot({
        
overview_data <- head(significant_counts,input$topN)
        
 ggplot(
 overview_data,
  aes(
  x = significant_count,
  y = reorder(genotype, significant_count))
  ) +
  geom_col(fill = "pink") +
          labs(
            title = "Genotypes with the most significant phenotypes",
            x = "Number of significant phenotypes",
            y = "Knockout genotype"
          ) +
          theme_minimal()

        })
}

# Run the application 
shinyApp(ui = ui, server = server)
