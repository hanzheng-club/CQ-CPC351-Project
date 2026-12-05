# Run from the repository root: Rscript scripts/run.R data outputs/draft-01
args <- commandArgs(trailingOnly=TRUE); stage <- "arguments"
tryCatch({
  if(length(args)!=2) stop("Usage: Rscript scripts/run.R <data-directory-or-canonical.csv> <new-output-directory>")
  input <- args[1]; out <- args[2]
  if(dir.exists(out) && length(list.files(out,all.files=TRUE,no..=TRUE))) stop("Output directory is not empty; choose a new directory.")
  if(!dir.exists(out) && !dir.create(out,recursive=TRUE)) stop("Cannot create output directory.")
  for(f in c("data","eda","segmentation","prediction")) source(file.path("R",paste0(f,".R")),encoding="UTF-8")
  stage <- "data"; prepared <- prepare_data(input)
  write.csv(prepared$data,file.path(out,"accepted_data.csv"),row.names=FALSE)
  write.csv(prepared$coverage,file.path(out,"coverage.csv"),row.names=FALSE)
  print(prepared$coverage)
  stage <- "exploration"; explore_data(prepared$data,out)
  stage <- "segmentation"; clusters <- segment_markets(prepared$data,out)
  print(clusters$profiles)
  stage <- "prediction"; prediction <- predict_adoption(prepared$data,out); print(prediction$metrics)
  cat("COMPLETE: outputs saved in",out,"\n")
}, error=function(e) {cat(paste0("ERROR [",stage,"]: ",conditionMessage(e),"; inspect the input or choose a fresh output directory. Earlier outputs may remain.\n"),file=stderr()); quit(status=1)})
