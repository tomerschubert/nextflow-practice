params.reads = "$HOME/yeast-rnaseq/data/raw/*.fastq.gz"

process COUNT_READS {
    publishDir "results/read_counts", mode: 'copy'
    input:
    path reads
    output:
    path "${reads.simpleName}.txt"
    script:
    """
    echo \$(( \$(gunzip -c ${reads} | wc -l) / 4 )) > ${reads.simpleName}.txt
    """
}

process FASTQC {
    publishDir "results/fastqc", mode: 'copy'
    input:
    path reads
    output:
    path "*_fastqc.html"
    script:
    """
    fastqc --outdir . ${reads}
    """
}

process FASTP {
    publishDir "results/fastp", mode: 'copy', pattern: "*.html"
    input:
    path reads
    output:
    path "${reads.simpleName}.clean.fastq.gz", emit: reads
    path "${reads.simpleName}.html", emit: report
    script:
    """
    fastp -i ${reads} -o ${reads.simpleName}.clean.fastq.gz --html ${reads.simpleName}.html --json ${reads.simpleName}.json --cut_front --cut_tail
    """
}

workflow {
    reads_ch = channel.fromPath(params.reads)
    FASTQC(reads_ch)
    FASTP(reads_ch)
    COUNT_READS(FASTP.out.reads)
}