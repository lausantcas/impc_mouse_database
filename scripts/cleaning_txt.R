library(tidyverse)
library(dplyr)
library(readr)

setwd("~/Documents/UNI/KCL/DATA CLEANING & MANAGEMENT/COURSEWORK/R_CODE")



##############################################################################################################################################################
# Contents of this script:
#
# 1. IMPC_PARAMETER_DESCRIPTION.TXT FILE CLEANING
# 2. IMPC_PROCEDURE.TXT FILE CLEANING
# 3. BESPOKETASK_HML.TXT FILE CLEANING
# 4. DISEASE_INFORMATION.TXT FILE CLEANING
#
##############################################################################################################################################################


##############################################################################################################################################################
# 1. IMPC_PARAMETER_DESCRIPTION.TXT FILE CLEANING
##############################################################################################################################################################

impc_parameter <- read_delim("./ORIGINAL_FILES/IMPC_parameter_description.txt", delim = ",") #imports into R and states that separated values by commas

impc_parameter_clean <- impc_parameter %>%
  mutate(across(where(is.character), str_squish)) #trim any extra spaces stored in the values in the data points

impc_parameter_clean <- impc_parameter_clean %>%
  mutate(across(c(name, description), ~ na_if(.x, "NA"))) #changes any NA strings to actual NA values

impc_parameter_clean <- impc_parameter_clean %>%
  mutate(across(c(name, description), ~ na_if(.x, ""))) #changes any blank values to NA <- allows for SQL to later on identify as NULL


#COLUMN 1 - impcParameterOrigId
parameter_column1 <- impc_parameter_clean$impcParameterOrigId
parameter_repeats <- nrow(impc_parameter_clean) - (length(unique(parameter_column1))) #test for repeat data points to clean
impc_parameter_clean[duplicated(parameter_column1), ] #isolate the duplicate rows for viewing/double checking
impc_parameter_clean <- impc_parameter_clean %>%
  distinct(impcParameterOrigId, .keep_all = TRUE) #remove the duplicate rows


#COLUMN 2 - name
parameter_column2 <- impc_parameter_clean$name
parameter_column2[!is.na(parameter_column2) & nchar(parameter_column2) > 200] #check meets length requirement (max value taken from SOP)
#met the length requirements so no further action required
parameter_column2[!is.na(parameter_column2) & parameter_column2 != "" & grepl("^_+|_+$", parameter_column2)] #check for any values that have any unnecessary starting or trailing _
#no misformatting found, no further action required


#COLUMN 3 - description
parameter_column3 <- impc_parameter_clean$description
parameter_column3[!is.na(parameter_column3) & parameter_column3 != "" & grepl("^_+|_+$", parameter_column3)] #check for any values that have any unnecessary starting or trailing _
parameter_column3 <- gsub("^_+|_+$", "", parameter_column3) #removes the starting and trailing _ from the strings


#COLUMN 4 - parameterId
parameter_column4 <- impc_parameter_clean$parameterId
parameter_pattern <- "^([A-Z0-9]+_){3}[A-Z0-9]+$" #sets a pattern to have to match so that the parameterId column is standardised against
#the ^ and $ indicate the beginning and end. the underscores are necessary and in the correct positions.
#the [] denomintates all the values that are allows in that section of the string - only uppercase letters and numbers
#the {3} tell us how many times that occurs before the next segment. i.e. three of ([A-Z0-9]+_) and then ending with [A-Z0-9]
#4 alphanumeric segments separated by 3 underscores
all(str_detect(parameter_column4, parameter_pattern), na.rm = TRUE) #returns TRUE if all values stored in the parameterId column match the pattern, excluding NA values
#returned TRUE so nothing further needed


write_csv(impc_parameter_clean, "impc_parameter_description_clean.csv") #create cleaned csv file



##############################################################################################################################################################
# 2. IMPC_PROCEDURE.TXT FILE CLEANING
##############################################################################################################################################################

impc_procedure <- read_delim("./ORIGINAL_FILES/IMPC_procedure.txt", delim = ",") #imports into R and states that separated values by commas

impc_procedure_clean <- impc_procedure %>%
  mutate(across(where(is.character), str_squish)) #trim any extra spaces stored in the values in the string


impc_procedure_clean <- impc_procedure_clean %>%
  mutate(across(c(name, description), ~ na_if(.x, "NA"))) #changes any NA strings to actual NA values

impc_procedure_clean <- impc_procedure_clean %>%
  mutate(across(c(name, description), ~ na_if(.x, ""))) #changes any blank values to NA <- allows for SQL to later on identify as NULL


#COLUMN 1 - name
procedure_column1 <- impc_procedure_clean$name
procedure_column1[!is.na(procedure_column1) & nchar(procedure_column1) > 200] #check meets length requirement (max value taken from SOP)
#met the length requirements so no further action required
procedure_column1[!is.na(procedure_column1) & procedure_column1 != "" & grepl("^_+|_+$", procedure_column1)] #check for any values that have any unnecessary starting or trailing _
#no misformatting found, no further action required


#COLUMN 2 - description
procedure_column2 <- impc_procedure_clean$description
procedure_column2[!is.na(procedure_column2) & procedure_column2 != "" & grepl("^_+|_+$", procedure_column2)] #check for any values that have any unnecessary starting or trailing _
#no trailing underscores found, no further action required


#COLUMN 3 - isMandatory
procedure_column3 <- impc_procedure_clean$isMandatory
procedure_column3[is.na(procedure_column3) | trimws(procedure_column3) == "" | !grepl("^(TRUE|FALSE)$", procedure_column3)] #checks that all values stored are boolean and that there are no NULL or NA
#met all requirements, no further action required


#COLUMN 4 - impcParameterOrigId
procedure_column4 <- impc_procedure_clean$impcParameterOrigId
impc_procedure_clean <- impc_procedure_clean %>%
  distinct(impcParameterOrigId, .keep_all = TRUE) #remove the duplicate rows
procedure_repeats <- nrow(impc_procedure_clean) - (length(unique(procedure_column4))) #test for repeat data points to clean
procedure_repeats #no repeats were found so nothing further needed here


write_csv(impc_procedure_clean, "impc_procedure_clean.csv") #create cleaned csv file



##############################################################################################################################################################
# 3. BESPOKETASK_HML.TXT FILE CLEANING
##############################################################################################################################################################

bespokeTask <- read_delim("./ORIGINAL_FILES/bespokeTask_hml.txt", delim = "\t") #imports into R and states that separated values by tab

bespokeTask_clean <- bespokeTask %>%
  mutate(across(where(is.character), str_squish)) #trim any extra spaces stored in the values in the data points

bespokeTask_clean <- bespokeTask_clean %>%
  mutate(across(where(is.character), ~ na_if(.x, "NA"))) #changes any NA strings to actual NA values

bespokeTask_clean <- bespokeTask_clean %>%
  mutate(across(where(is.character), ~ na_if(.x, ""))) #changes any blank values to NA <- allows for SQL to later on identify as NULL


#COLUMN 1 - Gene Stable ID (mouse)
bespoke_column1 <- bespokeTask_clean$`Gene stable ID` #to shorten the code I stored the column reference in a variable - also prevented further typo errors
bespoke_column1[!is.na(bespoke_column1) & nchar(bespoke_column1) != 18] #check first column meets length requirement
#met the length requirements so no further action required
mouse_pattern <- "^ENSMUSG[0-9]{1,11}$"
all(str_detect(bespoke_column1, mouse_pattern), na.rm = TRUE) #returns TRUE if all values stored in the column match the pattern, excluding NA values
#met the requirements for formatting so no further action required


#COLUMN 2 - Human Gene Stable ID
bespoke_column2 <- bespokeTask_clean$`Human gene stable ID`
bespoke_column2[!is.na(bespoke_column2) & nchar(bespoke_column2) != 15] #check meets length requirement
#met the length requirements so no further action required
human_pattern <- "^ENSG[0-9]{1,11}$"
all(str_detect(bespoke_column2, human_pattern), na.rm = TRUE) #returns TRUE if all values stored in the column match the pattern, excluding NA values
#met the requirements for formatting so no further action required


#COLUMN 3 - Human gene name
bespoke_column3 <- bespokeTask_clean$`Human gene name`
bespoke_column3[!is.na(bespoke_column3) & nchar(bespoke_column3) > 13] #check meets length requirement (max value taken from SOP)
#met the length requirements so no further action required
bespoke_column3[!is.na(bespoke_column3) & !grepl("^[A-Za-z0-9_-]+$", bespoke_column3)] #check that all values stored only contain alphanumeric hyphen or underscore values
#met the formatting requirements so no further action required


#COLUMN 4 - Last common ancestor with human
bespoke_column4 <- bespokeTask_clean$`Last common ancestor with Human`
bespoke_column4[!is.na(bespoke_column4) & !grepl("^[A-Za-z]+$", bespoke_column4)] #check that all values stored only contain letters
#met the formatting requirements so no further action required
unique(bespoke_column4) #visual check of all unique values stored in column to check for typos
bespoke_column4 <- sub("^(.)", "\\U\\1", bespoke_column4, perl = TRUE) #capitalizes the first letter stored in each data point of the column


#COLUMN 5 - Human homology type
bespoke_column5 <- bespokeTask_clean$`Human homology type`
bespoke_column5[!is.na(bespoke_column5) & !grepl("^[A-Za-z0-9_]+$", bespoke_column5)] #check that all values stored only contain alphanumeric values and underscores
#met the formatting requirements so no further action required
unique(bespoke_column5)#check values stored for typos


#COLUMN 6 - %id. target Human gene identical to query gene
bespoke_column6 <- bespokeTask_clean$`%id. target Human gene identical to query gene`
bespoke_column6[!is.na(bespoke_column6) & !(bespoke_column6 >= 0 & bespoke_column6 <= 100)] #test to see if there are any values stored outside the range of 0 to 100 percent, excluding NA
#all values met requirements, no further action required


#COLUMN 7 - Gene name (mouse)
bespoke_column7 <- bespokeTask_clean$`Gene name`
bespoke_column7[!is.na(bespoke_column7) & nchar(bespoke_column7) > 16] #check meets length requirement
bespoke_column7[!is.na(bespoke_column7) & !grepl("^[A-Za-z0-9()._-]+$", bespoke_column7)] #check that all values stored only contain allowed characters
#met requirements, no further action required


#COLUMN 8 - Vervet-AGM Gene Stable ID
bespoke_column8 <- bespokeTask_clean$`Vervet-AGM gene stable ID`
bespoke_column8[!is.na(bespoke_column8) & nchar(bespoke_column8) != 18] #check meets length requirement
#met the length requirements so no further action required
vervet_pattern <- "^ENSCSAG[0-9]{1,11}$"
all(str_detect(bespoke_column8, vervet_pattern), na.rm = TRUE) #returns TRUE if all values stored in the column match the pattern, excluding NA values
#met the requirements for formatting so no further action required


#COLUMN 9 - Vervet-AGM Gene Name
bespoke_column9 <- bespokeTask_clean$`Vervet-AGM gene name`
bespoke_column9[!is.na(bespoke_column9) & nchar(bespoke_column9) > 15] #checks max length requirement
#met the length requirements so no further action required
bespoke_column9[!is.na(bespoke_column9) & !grepl("^[A-Za-z0-9_-]+$", bespoke_column9)] #checks that all values in column are either NA or alphanumerical, allowing hyphen and underscores
#met the formatting requirements, no further action required


#COLUMN 10 - Last common ancestor with Vervet-AGM
bespokeTask_column10 <- bespokeTask_clean$`Last common ancestor with Vervet-AGM`
unique(bespokeTask_column10) #visual check of all unique values stored in column to check for typos
bespokeTask_column10 <- sub("^(.)", "\\U\\1", bespokeTask_column10, perl = TRUE) #capitalizes the first letter stored in each data point of the column


#COLUMN 11 - Vervet-AGM Homology Type
bespoke_column11 <- bespokeTask_clean$`Vervet-AGM homology type`
bespoke_column11[!is.na(bespoke_column11) & !grepl("^[A-Za-z0-9_]+$", bespoke_column11)] #check that all values stored only contain alphanumeric values and underscores
#met the formatting requirements so no further action required
unique(bespoke_column11)#check values stored for typos


#COLUMN 12 - %id. target Vervet-AGM gene identical to query gene
bespoke_column12 <- bespokeTask_clean$`%id. target Vervet-AGM gene identical to query gene`
bespoke_column12[!is.na(bespoke_column12) & !(bespoke_column12 >= 0 & bespoke_column12 <= 100)] #test to see if there are any values stored outside the range of 0 to 100 percent, excluding NA
#all values met requirements, no further action required


write_csv(bespokeTask_clean, "bespokeTask_clean.csv") #create cleaned csv file



##############################################################################################################################################################
# 4. DISEASE_INFORMATION.TXT FILE CLEANING
##############################################################################################################################################################

columns_disease = c("Human Gene Symbol", "Human Gene Name", "HGNC ID for human gene", 
                 "DO term name associated with human gene", "DO term ID associated with human gene", 
                 "Mouse genotype IDs associated with DO term", "Mouse Gene", "MGI Mouse Gene ID") #column names taken from top of DISEASE_INFORMATION.TXT comments

disease_info <- read_delim("./ORIGINAL_FILES/Disease_information.txt", delim = "\t", comment = "#", col_names = columns_disease)


disease_info_clean <- disease_info %>%
  mutate(across(where(is.character), str_squish)) #trim any extra spaces stored in the values in the data points


disease_info_clean <- disease_info_clean %>%
  mutate(across(where(is.character), ~ na_if(.x, "NA"))) #changes any NA strings to actual NA values

disease_info_clean <- disease_info_clean %>%
  mutate(across(where(is.character), ~ na_if(.x, ""))) #changes any blanks to NA values <- allows for SQL to later on identify as NULL


#COLUMN 1 - Human Gene Symbol
disease_column1 <- disease_info_clean$`Human Gene Symbol`
disease_column1[!is.na(disease_column1) & nchar(disease_column1) > 13] #check meets length requirement (max value taken from SOP)
#met the length requirements so no further action required
disease_column1[!is.na(disease_column1) & !grepl("^[A-Za-z0-9_-]+$", disease_column1)] #check that all values stored only contain alphanumeric hyphen or underscore values
#met the formatting requirements so no further action required


#COLUMN 2 - Human Gene Name
disease_column2 <- disease_info_clean$`Human Gene Name`
disease_column2[!is.na(disease_column2) & !grepl("^[A-Za-z0-9 .,'()+/:;-]+$", disease_column2)] #check that all values stored only contain alphanumerical values and punctuation matching the HGNC standards for data
#met the formatting requirements so no further action required


#COLUMN 3 - HGNC ID for human gene
disease_column3 <- disease_info_clean$`HGNC ID for human gene`
HGNC_pattern <- "^HGNC:[0-9]+$"
all(str_detect(disease_column3, HGNC_pattern), na.rm = TRUE) #returns TRUE if all values stored in the column match the pattern, excluding NA values
#met the requirements for formatting so no further action required


#COLUMN 4 - DO term name associated with human gene
disease_column4 <- disease_info_clean$`DO term name associated with human gene`
disease_column4[!is.na(disease_column4) & !grepl("^[A-Za-z0-9 .,'()+/:;-]+$", disease_column4)] #check that all values stored only contain alphanumerical values and punctuation matching the HGNC standards for data
#met the formatting requirements so no further action required


#COLUMN 5 - DO term ID associated with human gene
disease_column5 <- disease_info_clean$`DO term ID associated with human gene`
DOID_pattern <- "^DOID:[0-9]+$"
all(str_detect(disease_column5, DOID_pattern), na.rm = TRUE) #returns TRUE if all values stored in the column match the pattern, excluding NA values
#met the requirements for formatting so no further action required


#COLUMN 7 - Mouse Gene
disease_column7 <- disease_info_clean$`Mouse Gene`
disease_column7[!is.na(disease_column7) & nchar(disease_column7) > 13] #check meets length requirement (max taken from SOP)
disease_column7[!is.na(disease_column7) & !grepl("^[A-Za-z0-9()._-]+$", disease_column7)] #check that all values stored only contain allowed characters
#met requirements, no further action required


#COLUMN 8 - MGI Mouse Gene ID
disease_column8 <- disease_info_clean$`MGI Mouse Gene ID`
disease_column8[!is.na(disease_column8) & nchar(disease_column8) > 11] #check meets length requirement (max taken from SOP)
DOID_pattern <- "^MGI:[0-9]{1,7}$"
all(str_detect(disease_column8, DOID_pattern), na.rm = TRUE) #returns TRUE if all values stored in the column match the pattern, excluding NA values
#met the requirements for formatting so no further action required


#COLUMN 6 - Mouse genotype IDs associated with DO term
disease_info_clean <- disease_info_clean %>%
  separate_longer_delim(`Mouse genotype IDs associated with DO term`, delim = "|") #creates new rows and separates all the MGI values in the column into their own rows so only one MGI values is stored per cell

disease_column6 <- disease_info_clean$`Mouse genotype IDs associated with DO term`
disease_column6[!is.na(disease_column6) & nchar(disease_column6) > 11] #check meets length requirement (max taken from SOP)
DOID_pattern <- "^MGI:[0-9]{1,7}$"
all(str_detect(disease_column6, DOID_pattern), na.rm = TRUE) #returns TRUE if all values stored in the column match the pattern, excluding NA values
#met the requirements for formatting so no further action required



write_csv(disease_info_clean, "disease_info_clean.csv")

