// Exercise: compare BRCA against LUAD, then add LUSC with a channel.
// Run Nextflow from analysis/, with the data in ../data/.
// Choose either the R scripts or the Python scripts for both steps.
// The template is commented out: uncomment and complete each section.
// Use the cohort and gene arguments from Exercise 1, plus the new --data option.

// params.cohort = 'BRCA'
// params.genes  = 'KRAS PIK3CA'
// params.data   = '../data'

// process COMPARE_DEPENDENCY {
//     publishDir 'results', mode: 'copy'
//
//     input:
//     // TODO: declare the cohort as a value, and Model.csv,
//     // CRISPRGeneEffect.csv, and the comparison script as paths.
//
//     output:
//     // TODO: name the single summary table written by the script.
//
//     script:
//     // TODO: run the comparison with its interpreter and --workers 1.
//     // The CSVs are staged into the task directory, so pass --data .
//     """
//     """
// }

// process PLOT_DEPENDENCY {
//     publishDir 'results', mode: 'copy'
//
//     input:
//     // TODO: declare the summary table and the plotting script as paths,
//     // and the cohort as a value.
//
//     output:
//     // TODO: name the single PDF written by the plotting script.
//
//     script:
//     // TODO: pass the cohort to the plotting script.
//     """
//     """
// }

// workflow {
//     // TODO: create file objects for the two CSVs and the two scripts with file().
//     // TODO: call COMPARE_DEPENDENCY, then pass its output to PLOT_DEPENDENCY.
//     // The channel that connects the two calls defines the dependency.
// }
