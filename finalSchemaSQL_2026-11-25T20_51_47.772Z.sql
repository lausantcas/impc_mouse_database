CREATE TABLE IF NOT EXISTS `mouse_gene_jt` (
	`mouse_gene_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_gene_name_symbol` VARCHAR(50) NOT NULL UNIQUE,
	PRIMARY KEY(`mouse_gene_pk`)
);


CREATE TABLE IF NOT EXISTS `MGI_mouse_jt` (
	`mgi_mouse_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_gene_pk` INTEGER NOT NULL,
	`mgi_mouse` VARCHAR(20) NOT NULL UNIQUE,
	PRIMARY KEY(`mgi_mouse_pk`)
);


CREATE TABLE IF NOT EXISTS `mouse` (
	`mouse_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_gene_pk` INTEGER NOT NULL,
	`mgi_mouse_pk` INTEGER,
	`mouse_gene_stable_pk` INTEGER,
	PRIMARY KEY(`mouse_pk`)
);


CREATE TABLE IF NOT EXISTS `collaborator_query_gene` (
	`query_gene_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_gene_pk` INTEGER NOT NULL UNIQUE,
	PRIMARY KEY(`query_gene_pk`)
);


CREATE TABLE IF NOT EXISTS `last_ancestor` (
	`last_common_ancestor_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`last_common_ancestor_with_human` INTEGER,
	`human_homology_type` INTEGER,
	`last_common_ancestor_vervet_amg` INTEGER,
	`vervet_amg_homology_type` INTEGER,
	PRIMARY KEY(`last_common_ancestor_pk`)
);


CREATE TABLE IF NOT EXISTS `human` (
	`human_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_pk` INTEGER NOT NULL,
	`last_common_ancestor_pk` INTEGER,
	`human_gene_symbol_pk` INTEGER,
	`human_gene_name_pk` INTEGER,
	`HGNC_ID_human_pk` INTEGER,
	`human_gene_stable_ID_pk` INTEGER,
	`percent_target_human_gene_identical_query` FLOAT,
	PRIMARY KEY(`human_pk`)
);


CREATE TABLE IF NOT EXISTS `vervet_amg` (
	`vervet_amg_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_pk` INTEGER NOT NULL,
	`last_common_ancestor_pk` INTEGER,
	`vervet_amg_gene_stable_id_pk` INTEGER,
	`vervet_amg_gene_name` INTEGER,
	`percent_target_Vervet_AGM_gene_identical_query` FLOAT,
	PRIMARY KEY(`vervet_amg_pk`)
);


CREATE TABLE IF NOT EXISTS `species_homology` (
	`species_homology_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_pk` INTEGER NOT NULL,
	`last_common_ancestor_pk` INTEGER,
	`species_name` VARCHAR(100) NOT NULL,
	`species_gene_stable_id` VARCHAR(255) NOT NULL,
	`species_gene_name` VARCHAR(255),
	`percent_target_species_gene_identical_query` FLOAT,
	PRIMARY KEY(`species_homology_pk`)
);


CREATE TABLE IF NOT EXISTS `DO_association_jt` (
	`DO_association_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`DO_term_name_associated_with_human_gene` VARCHAR(255) NOT NULL,
	`DO_term_ID_associated_with_human_gene` VARCHAR(30) NOT NULL UNIQUE,
	PRIMARY KEY(`DO_association_pk`)
);


CREATE TABLE IF NOT EXISTS `mouse_genotype_ID_x_DO` (
	`ID_x_DO_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`DO_association_pk` INTEGER NOT NULL,
	`mgi_mouse_pk` INTEGER NOT NULL,
	PRIMARY KEY(`ID_x_DO_pk`),
	CONSTRAINT `uq_mgi_do` UNIQUE (`mgi_mouse_pk`, `DO_association_pk`)
);


CREATE TABLE IF NOT EXISTS `IMPC_procedure` (
	`IMPC_procedure_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`name` VARCHAR(100) NOT NULL,
	`description` TEXT,
	`isMandatory` BOOLEAN NOT NULL,
	`impcParameterOrigId` INTEGER,
	PRIMARY KEY(`IMPC_procedure_pk`)
);


CREATE TABLE IF NOT EXISTS `parameterID_jt` (
	`parameter_ID_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`parameter_ID` VARCHAR(30) NOT NULL UNIQUE,
	PRIMARY KEY(`parameter_ID_pk`)
);


CREATE TABLE IF NOT EXISTS `IMPC_parameter_description` (
	`IMPC_par_desc_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`parameter_ID_pk` INTEGER NOT NULL,
	`name` VARCHAR(255) NOT NULL,
	`description` TEXT,
	`impcParameterOrigId` INTEGER,
	PRIMARY KEY(`IMPC_par_desc_pk`)
);


CREATE TABLE IF NOT EXISTS `impcParameter_jt` (
	`impcParameter_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`impcParameterOrigId` INTEGER NOT NULL UNIQUE,
	PRIMARY KEY(`impcParameter_pk`)
);


CREATE TABLE IF NOT EXISTS `parameter_group` (
	`parameter_group_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`IMPC_par_desc_pk` INTEGER,
	`IMPC_procedure_pk` INTEGER,
	`group_name` VARCHAR(100) NOT NULL UNIQUE,
	PRIMARY KEY(`parameter_group_pk`)
);


CREATE TABLE IF NOT EXISTS `parameter_group_member` (
	`group_member_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`parameter_group_pk` INTEGER NOT NULL,
	`parameter_ID_pk` INTEGER NOT NULL,
	PRIMARY KEY(`group_member_pk`),
	CONSTRAINT `uq_group_param` UNIQUE (`parameter_group_pk`, `parameter_ID_pk`)
);


CREATE TABLE IF NOT EXISTS `analysis_table` (
	`analysisID` VARCHAR(15) NOT NULL UNIQUE,
	`parameterID` INTEGER,
	`mouse_gene_symbol` INTEGER NOT NULL,
	`gene_accession_ID_MGI` INTEGER NOT NULL,
	`allele_symbol` INTEGER,
	`strain_name` INTEGER,
	`p_value` FLOAT,
	`paramater_name` VARCHAR(255),
	`mouse_life_stage_pk` INTEGER,
	PRIMARY KEY(`analysisID`)
);


CREATE TABLE IF NOT EXISTS `lacZ` (
	`lacz_pk` INTEGER NOT NULL UNIQUE,
	`analysisID` VARCHAR(15) NOT NULL UNIQUE,
	`lacz_blood` INTEGER,
	`lacz_brain` INTEGER,
	`lacz_colon` INTEGER,
	`lacz_eye` INTEGER,
	`lacz_heart` INTEGER,
	`lacz_kidney` INTEGER,
	`lacz_liver` INTEGER,
	`lacz_lung` INTEGER,
	`lacz_skeletal_muscle` INTEGER,
	`lacz_skin` INTEGER,
	`lacz_vascular_system` INTEGER,
	PRIMARY KEY(`lacz_pk`)
);


CREATE TABLE IF NOT EXISTS `mouse_gene_stable_id` (
	`mouse_gene_stable_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`gene_stable_id` VARCHAR(255),
	PRIMARY KEY(`mouse_gene_stable_pk`)
);


CREATE TABLE IF NOT EXISTS `human_gene_symbol` (
	`human_gene_symbol_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`human_gene_symbol` VARCHAR(255),
	PRIMARY KEY(`human_gene_symbol_pk`)
);


CREATE TABLE IF NOT EXISTS `human_gene_name` (
	`human_gene_name_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`human_gene_name` VARCHAR(255),
	PRIMARY KEY(`human_gene_name_pk`)
);


CREATE TABLE IF NOT EXISTS `HGNC_ID_human` (
	`HGNC_ID_human_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`HGNC_ID_human` VARCHAR(255),
	PRIMARY KEY(`HGNC_ID_human_pk`)
);


CREATE TABLE IF NOT EXISTS `human_gene_stable_ID` (
	`human_gene_stable_ID_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`human_gene_stable_ID` VARCHAR(255),
	PRIMARY KEY(`human_gene_stable_ID_pk`)
);


CREATE TABLE IF NOT EXISTS `lacZ_status` (
	`lacZ_status_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`lacZ_status` VARCHAR(255),
	PRIMARY KEY(`lacZ_status_pk`)
);


CREATE TABLE IF NOT EXISTS `homology_type` (
	`homology_type_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`homology_type` VARCHAR(255),
	PRIMARY KEY(`homology_type_pk`)
);


CREATE TABLE IF NOT EXISTS `last_common` (
	`last_common_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`last_common_ancestor` VARCHAR(255),
	PRIMARY KEY(`last_common_pk`)
);


CREATE TABLE IF NOT EXISTS `vervet_amg_gene_name` (
	`vervet_amg_gene_name_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`vervet_amg_gene_name` VARCHAR(255),
	PRIMARY KEY(`vervet_amg_gene_name_pk`)
);


CREATE TABLE IF NOT EXISTS `vervet_amg_gene_stable_id` (
	`vervet_amg_gene_stable_id_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`vervet_amg_gene_stable_id` VARCHAR(255),
	PRIMARY KEY(`vervet_amg_gene_stable_id_pk`)
);


CREATE TABLE IF NOT EXISTS `mouse_life_stage` (
	`mouse_life_stage_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`mouse_life_stage` VARCHAR(255),
	PRIMARY KEY(`mouse_life_stage_pk`)
);


CREATE TABLE IF NOT EXISTS `strain_name` (
	`strain_name_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`strain_name` VARCHAR(255),
	PRIMARY KEY(`strain_name_pk`)
);


CREATE TABLE IF NOT EXISTS `allele_symbol` (
	`allele_symbol_pk` INTEGER NOT NULL AUTO_INCREMENT UNIQUE,
	`allele_symbol` VARCHAR(255),
	PRIMARY KEY(`allele_symbol_pk`)
);


ALTER TABLE `MGI_mouse_jt`
ADD FOREIGN KEY(`mouse_gene_pk`) REFERENCES `mouse_gene_jt`(`mouse_gene_pk`)
ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE `mouse`
ADD FOREIGN KEY(`mouse_gene_pk`) REFERENCES `mouse_gene_jt`(`mouse_gene_pk`)
ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE `mouse`
ADD FOREIGN KEY(`mgi_mouse_pk`) REFERENCES `MGI_mouse_jt`(`mgi_mouse_pk`)
ON UPDATE CASCADE ON DELETE SET NULL;
ALTER TABLE `collaborator_query_gene`
ADD FOREIGN KEY(`mouse_gene_pk`) REFERENCES `mouse_gene_jt`(`mouse_gene_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `human`
ADD FOREIGN KEY(`mouse_pk`) REFERENCES `mouse`(`mouse_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `human`
ADD FOREIGN KEY(`last_common_ancestor_pk`) REFERENCES `last_ancestor`(`last_common_ancestor_pk`)
ON UPDATE CASCADE ON DELETE SET NULL;
ALTER TABLE `vervet_amg`
ADD FOREIGN KEY(`mouse_pk`) REFERENCES `mouse`(`mouse_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `vervet_amg`
ADD FOREIGN KEY(`last_common_ancestor_pk`) REFERENCES `last_ancestor`(`last_common_ancestor_pk`)
ON UPDATE CASCADE ON DELETE SET NULL;
ALTER TABLE `species_homology`
ADD FOREIGN KEY(`mouse_pk`) REFERENCES `mouse`(`mouse_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `species_homology`
ADD FOREIGN KEY(`last_common_ancestor_pk`) REFERENCES `last_ancestor`(`last_common_ancestor_pk`)
ON UPDATE CASCADE ON DELETE SET NULL;
ALTER TABLE `mouse_genotype_ID_x_DO`
ADD FOREIGN KEY(`DO_association_pk`) REFERENCES `DO_association_jt`(`DO_association_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `mouse_genotype_ID_x_DO`
ADD FOREIGN KEY(`mgi_mouse_pk`) REFERENCES `MGI_mouse_jt`(`mgi_mouse_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `IMPC_parameter_description`
ADD FOREIGN KEY(`parameter_ID_pk`) REFERENCES `parameterID_jt`(`parameter_ID_pk`)
ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE `parameter_group_member`
ADD FOREIGN KEY(`parameter_group_pk`) REFERENCES `parameter_group`(`parameter_group_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `parameter_group_member`
ADD FOREIGN KEY(`parameter_ID_pk`) REFERENCES `parameterID_jt`(`parameter_ID_pk`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `analysis_table`
ADD FOREIGN KEY(`parameterID`) REFERENCES `parameterID_jt`(`parameter_ID_pk`)
ON UPDATE CASCADE ON DELETE SET NULL;
ALTER TABLE `analysis_table`
ADD FOREIGN KEY(`mouse_gene_symbol`) REFERENCES `mouse_gene_jt`(`mouse_gene_pk`)
ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE `analysis_table`
ADD FOREIGN KEY(`gene_accession_ID_MGI`) REFERENCES `MGI_mouse_jt`(`mgi_mouse_pk`)
ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`analysisID`) REFERENCES `analysis_table`(`analysisID`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `mouse`
ADD FOREIGN KEY(`mouse_gene_stable_pk`) REFERENCES `mouse_gene_stable_id`(`mouse_gene_stable_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `human`
ADD FOREIGN KEY(`human_gene_symbol_pk`) REFERENCES `human_gene_symbol`(`human_gene_symbol_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `human`
ADD FOREIGN KEY(`human_gene_name_pk`) REFERENCES `human_gene_name`(`human_gene_name_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `human`
ADD FOREIGN KEY(`HGNC_ID_human_pk`) REFERENCES `HGNC_ID_human`(`HGNC_ID_human_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `human`
ADD FOREIGN KEY(`human_gene_stable_ID_pk`) REFERENCES `human_gene_stable_ID`(`human_gene_stable_ID_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `last_ancestor`
ADD FOREIGN KEY(`last_common_ancestor_with_human`) REFERENCES `last_common`(`last_common_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `last_ancestor`
ADD FOREIGN KEY(`last_common_ancestor_vervet_amg`) REFERENCES `last_common`(`last_common_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `vervet_amg`
ADD FOREIGN KEY(`vervet_amg_gene_stable_id_pk`) REFERENCES `vervet_amg_gene_stable_id`(`vervet_amg_gene_stable_id_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `vervet_amg`
ADD FOREIGN KEY(`vervet_amg_gene_name`) REFERENCES `vervet_amg_gene_name`(`vervet_amg_gene_name_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_vascular_system`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_skin`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_skeletal_muscle`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_lung`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_liver`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_kidney`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_heart`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_eye`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_colon`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_brain`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacZ`
ADD FOREIGN KEY(`lacz_blood`) REFERENCES `lacZ_status`(`lacZ_status_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `last_ancestor`
ADD FOREIGN KEY(`human_homology_type`) REFERENCES `homology_type`(`homology_type_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `last_ancestor`
ADD FOREIGN KEY(`vervet_amg_homology_type`) REFERENCES `homology_type`(`homology_type_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `analysis_table`
ADD FOREIGN KEY(`mouse_life_stage_pk`) REFERENCES `mouse_life_stage`(`mouse_life_stage_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `analysis_table`
ADD FOREIGN KEY(`allele_symbol`) REFERENCES `allele_symbol`(`allele_symbol_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `analysis_table`
ADD FOREIGN KEY(`strain_name`) REFERENCES `strain_name`(`strain_name_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `IMPC_parameter_description`
ADD FOREIGN KEY(`impcParameterOrigId`) REFERENCES `impcParameter_jt`(`impcParameter_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `IMPC_procedure`
ADD FOREIGN KEY(`impcParameterOrigId`) REFERENCES `impcParameter_jt`(`impcParameter_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `parameter_group`
ADD FOREIGN KEY(`IMPC_par_desc_pk`) REFERENCES `IMPC_parameter_description`(`IMPC_par_desc_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `parameter_group`
ADD FOREIGN KEY(`IMPC_procedure_pk`) REFERENCES `IMPC_procedure`(`IMPC_procedure_pk`)
ON UPDATE NO ACTION ON DELETE NO ACTION;