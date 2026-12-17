// Exercise: compare BRCA against LUAD, then add LUSC with a channel.
// Run Nextflow from analysis/, with the data in ../data/.
// Choose either the R scripts or the Python scripts for both steps.
// The template is commented out: uncomment and complete each section.
// Use the cohort and gene arguments from Exercise 1, plus the new --data option.

params.cohort = 'BRCA'
params.genes  = 'KRAS PIK3CA'
params.data   = '../data'
params.md5file = '../data/md5sums.txt'

process DOWNLOAD{
    publishDir params.data, mode: 'copy'

    input:
    val filename
    val url
    val md5

    output:
    path filename

    script:
    """
    curl -fL --retry 3 -o '${filename}' '${url}'
    echo '${md5}  ${filename}' | md5sum -c -
    """
}

process COMPARE_DEPENDENCY {
    publishDir 'results', mode: 'copy'

    input:
    val cohort
    path model
    path gene_effect
    path compare_py
    
    output:
    path "compare_dependency-${cohort}.tsv"

    script:
    """
    python ${compare_py} --workers 1 --cohort ${cohort} --data . ${params.genes}
    """
}

//process PLOT_DEPENDENCY {
    //publishDir 'results', mode: 'copy'

    //input:
    // TODO: declare the summary table and the plotting script as paths,
    // and the cohort as a value.

    //output:
    // TODO: name the single PDF written by the plotting script.

    //script:
    // TODO: pass the cohort to the plotting script.
    //"""
    //"""
//}

workflow {
    filenames = channel.of('Model.csv', 'CRISPRGeneEffect.csv')
    urls = channel.of('https://ndownloader.figshare.com/files/51065297', 'https://ndownloader.figshare.com/files/51064667')
    md5s = channel.of('675210d17675f3517b0ce39a3c274f16', '6edf7ade09b9b34199210b559d4745d3')

    DOWNLOAD(filenames, urls, md5s)

    model       = file("${params.data}/Model.csv")
    gene_effect = file("${params.data}/CRISPRGeneEffect.csv")
    compare_py  = file("./compare_dependency.py")

    COMPARE_DEPENDENCY(params.cohort, model, gene_effect, compare_py)

    // TODO: create file objects for the two CSVs and the two scripts with file().
    // TODO: call COMPARE_DEPENDENCY, then pass its output to PLOT_DEPENDENCY.
    // The channel that connects the two calls defines the dependency.
}
