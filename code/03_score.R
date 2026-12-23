# Predictions for Phase 4. Inputs only contain calendar and completed history.
score_frozen <- function(f,z){
 stopifnot(f$winner=="nb",all(f$classifier=="logit"))
 id <- as.character(z$hr+24*z$workingday)
 fallback <- ifelse(is.finite(z$profile),z$profile,f$typical[id])
 count <- fallback
 probs <- f$freq[id,,drop=FALSE]
 j <- which(z$ready)
 if(length(j)){
  m <- model.matrix(~log1p(profile)+log1p(week)+change*workingday,z[j,])
  n <- model.matrix(~sqrt(profile)+week+delta*workingday,z[j,])
  b <- f$reg[[f$winner]]
  stopifnot(identical(colnames(m),names(b)),nrow(m)==length(j),nrow(n)==length(j))
  count[j] <- exp(drop(m%*%b))
  for(k in names(f$classifier)){
   g <- f$classification[[k]][[f$classifier[k]]]
   stopifnot(identical(colnames(n),names(g)))
   probs[j,k] <- plogis(drop(n%*%g))
  }
 }
 stopifnot(all(is.finite(count)),all(is.finite(probs)))
 list(count=count,probs=probs,fallback=!z$ready)
}
