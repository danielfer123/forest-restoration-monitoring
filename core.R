sp <- c(JP="Juglans pyriformis",PL="Persea longipes",PS="Persea schiedeana",QD="Quercus delgadoana",QM="Quercus meavei",QCa="Quercus calophylla",QCo="Quercus cortesii",QG="Quercus germana",QP="Quercus pinnativenulosa",QS="Quercus sartorii",QX="Quercus xalapensis")
vis <- c("surv_0","surv_1","surv_2")
rate <- function(x){
 n <- sum(!is.na(x)); v <- sum(x,na.rm=TRUE)
 data.frame(assessed=n,alive=v,dead=n-v,unknown=length(x)-n,pct=if(n) 100*v/n else NA_real_)
}
# Validation and derived fields, shared by the Dryad file and the Kobo download.
prepare <- function(d){
 if(!"source_id" %in% names(d)) d$source_id <- seq_len(nrow(d))
 d$flag <- unname(apply(d[vis],1,function(x) any(diff(x[!is.na(x)])>0)))
 d$missing <- unname(rowSums(is.na(d[1:14])))
 d$care <- unname(ifelse(is.na(d$care_2),"Unknown",c(full="Full",limited="Limited",no="None")[d$care_2]))
 d$land <- unname(c(coffee="Shaded coffee",secondary="Secondary forest",pasture="Pasture")[d$landuse])
 d$tree <- paste(d$species, sp[d$species])
 stopifnot("Unknown species code"=all(d$species %in% names(sp)),
  "Missing site, coordinate or land use"=!anyNA(d[c("site_id","latitude","longitude","land")]),
  "Survival must be 0, 1 or blank"=all(unlist(d[vis]) %in% c(0,1,NA)),
  "Unknown care value"=all(c(d$care_1,d$care_2) %in% c("full","limited","no",NA)),
  "Coordinates out of range"=all(abs(d$latitude)<=90,abs(d$longitude)<=180))
 for(v in c("latitude","longitude","landuse","care_1","care_2","CMD","elevation"))
  if(any(tapply(d[[v]],d$site_id,function(y)length(unique(y)))>1)) stop("A site has conflicting values for ",v)
 d
}
raw <- read.csv("dryad.csv")
names(raw)[1] <- "site_id"
d <- prepare(raw)
stopifnot(setequal(d$site_id,c(1:15,17:54,59:62)))
pct <- function(x)ifelse(is.na(x),"No data",sprintf("%.1f%%",x))
# Illustrative follow-up rule, not an official or study threshold.
LOW_SURVIVAL <- 50
MIN_ASSESSED <- 10
# Resample assessed sites with replacement, retaining their full selected counts.
estimate <- function(z,col,B=2000L){
 y <- z[[col]]
 a <- rate(y)
 ids <- z$site_id[!is.na(y)]
 n <- length(unique(ids))
 ci <- c(NA_real_,NA_real_)
 if(n>=5){
  m <- rowsum(cbind(alive=y[!is.na(y)],total=rep(1,length(ids))),ids)
  set.seed(42)
  idx <- matrix(sample.int(n,n*B,replace=TRUE),n)
  draws <- function(j) colSums(matrix(m[as.vector(idx),j],n))
  ci <- unname(quantile(100*draws(1)/draws(2),c(.025,.975)))
 }
 data.frame(a,sites=n,low=ci[1],high=ci[2])
}
compare <- function(z,g,col,B=2000L){
 groups <- split(z,z[[g]])
 do.call(rbind,lapply(names(groups),function(i)data.frame(label=i,estimate(groups[[i]],col,B))))
}
history <- function(z) data.frame(Month=c(1,12,24),do.call(rbind,lapply(vis,function(v)estimate(z,v,10000L))))
siteTable <- function(z,col){
 do.call(rbind,lapply(split(z,z$site_id),function(w){
  a <- rate(w[[col]])
  low <- a$assessed>=MIN_ASSESSED && a$pct<LOW_SURVIVAL
  action <- c(if(low)"Low survival: field visit",if(!a$assessed)"Check entire visit log" else if(a$unknown>0)"Recover missing outcomes",
    if(any(w$flag))"Verify tags across visits",if(w$care[1]=="Unknown")"Check care log" else if(w$care[1]=="None")"Review maintenance context")
  data.frame(label=w$site_id[1],w[1,c("latitude","longitude","elevation","CMD")],a,
    low_survival=low,flags=sum(w$flag),care=w$care[1],action=if(length(action))paste(action,collapse=" / ") else if(a$assessed<MIN_ASSESSED)"Too few records to rate survival" else "Routine review")
 }))
}
scenarios <- function(z,col){
 y <- z[[col]]
 f <- z$flag & !is.na(y)
 ys <- list("Recorded outcomes"=y,"Unknown as dead"=replace(y,is.na(y),0),
  "Unknown as alive"=replace(y,is.na(y),1),"Exclude flagged histories"=y[!z$flag],
  "Flagged known as dead"=replace(y,f,0),"Flagged known as alive"=replace(y,f,1))
 do.call(rbind,lapply(names(ys),function(i) data.frame(Scenario=i,Alive=sum(ys[[i]],na.rm=TRUE),
 Denominator=sum(!is.na(ys[[i]])),Percent=pct(rate(ys[[i]])$pct))))
}
growth <- function(z){
 do.call(rbind,lapply(split(z,z$species),function(w){
  x<-na.omit(w$RGR_2)
  data.frame(Code=w$species[1],Available=length(x),Negative=sum(x<0),Median=median(x))
 }))
}
