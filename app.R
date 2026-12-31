source("core.R",local=TRUE)
source("kobo.R",local=TRUE)

library(shiny)
library(plotly)
library(leaflet)
choice <- function(id,label,v) selectInput(id,label,c("All",sort(unique(v))))
card <- function(title,...) tags$section(h4(title),...)
ui <- fluidPage(lang="en",title="Restoration monitoring | Mexico",tags$head(tags$style(HTML("
body{background:#eff4f1;color:#153e37;font:15px/1.5 system-ui,sans-serif}
.container-fluid{max-width:1320px;padding:18px}
header{background:linear-gradient(115deg,#103d36,#206452);color:white;padding:25px 29px;border-radius:18px;margin-bottom:18px}
h1{font:36px Georgia;margin:8px 0}header small{color:#d6ed9d;letter-spacing:2px}
section,.metrics>div{background:white;border:1px solid #dde6df;border-radius:15px;padding:18px;margin-bottom:16px}
.metrics{display:grid;grid-template-columns:repeat(4,1fr);gap:12px}.metrics>div:first-child{background:#daefbd}
.metrics b{display:block;font-size:29px}h4{font-weight:650;margin:0 0 12px}
.nav-tabs{margin-bottom:15px}a{color:#126552}.btn{background:#175748;color:white;border:0;padding:9px 15px}
section{overflow:auto}small{color:#46625b} .form-group{margin-bottom:6px}
@media(max-width:800px){.metrics{grid-template-columns:1fr 1fr;gap:6px}.metrics b{font-size:22px}h1{font-size:27px}.metrics>div{padding:10px}}
"))),
 tags$header(tags$small("MEXICO   /   MONTANE CLOUD FOREST     •     2.2"),h1("Forest restoration monitoring"),"Independent secondary analysis by Daniel Fernando Angulo Cerón · Toledo-Aceves (2026), Dryad"),
 fluidRow(column(4,choice("tree","Species",d$tree)),column(3,choice("land","Land use",d$land)),column(3,choice("care","Site care (year 2)",d$care)),column(2,selectInput("month","Assessment",c("Month 1"="surv_0","Month 12"="surv_1","Month 24"="surv_2"),selected="surv_2"))),
 div(style="margin:12px 0",actionButton("reset","Reset")," ",downloadButton("csv","Selection CSV")," ",downloadButton("actions","Site review CSV")),
 uiOutput("source"),uiOutput("metrics"),uiOutput("note"),
 tabsetPanel(
 tabPanel("Overview",fluidRow(column(6,card("Recorded survival by visit",plotlyOutput("trend",height="340px"),"Separate denominators per visit. Lines connect observations only. Error bars show site bootstrap intervals.")),column(6,card("Restoration sites",leafletOutput("map",height="340px"),"Generalized locations. Nested circles are sites sharing one position. Orange-red means no assessed saplings."))),card("Monitoring visits",tableOutput("visits"))),
 tabPanel("Species & management",fluidRow(column(6,card("Survival by species",plotlyOutput("species",height="520px"))),column(6,card("Site care (year 2)",plotlyOutput("management",height="260px")),card("Land use",plotlyOutput("use",height="260px")))),p("Points show observed survival and lines show site bootstrap intervals when at least five sites were assessed. Year 2 care groups are retrospective for earlier visits. Differences do not establish a treatment effect.")),
 tabPanel("Environment",fluidRow(column(6,card("Elevation",plotlyOutput("elev"))),column(6,card("Climate moisture deficit",plotlyOutput("cmd")))),p("Each point represents one site with a known outcome. Sites may have different sample sizes."),card("Relative height growth · month 24 only",p("RGR_2 is available only for survivors. Negative values are retained for review. These medians use the source scale and do not describe all planted trees."),tableOutput("growth"))),
 tabPanel("Data quality",card("Checks across all visits",textOutput("qc"),tableOutput("missing"),"Flags indicate a recorded death followed by a live observation. Check tags, resprouting and transcription before recoding. Repeated values alone do not identify duplicate trees."),
 card("Planting design · Dryad snapshot, unresolved differences",p("The Dryad abstract describes 40 saplings of 11 species in 57 sites. Read as 40 per site, that is 2,280; the file has 2,095 records (21–45 per site)."),p("The abstract lists 14 pasture, 10 shaded coffee and 36 secondary forest sites, which totals 60. The file has 11 pasture sites and 57 in total."),p("Confirm both with the data owner. Do not add inferred deaths."))),
 tabPanel("Sensitivity",card("What if the status assumptions change?",tableOutput("scenario"),p("The first row uses the recorded data. The next two set all unknown outcomes to dead or alive. These bounds describe missing status only, not sampling uncertainty."),textOutput("impact"),"The last two rows recode only known outcomes in flagged histories. Flags use all visits, even when viewing an earlier month. No source values are changed.")),
 tabPanel("Monitoring & evaluation",card("Follow-up by site",p(sprintf("Order: missing outcomes, then sites below %d%% survival (worst first), then flagged histories. The threshold is illustrative and applies only with at least %d assessed saplings. Counts reflect the filters. Care is an observation, not an assigned treatment.",LOW_SURVIVAL,MIN_ASSESSED)),downloadButton("actions2","Download review queue"),tableOutput("queue")),
 card("Proposed monitoring protocol",p("This is a proposal for a future project, not a description of an existing team. At months 1, 12 and 24, a data lead would check assessed / selected records and report sites with no known status. A field coordinator would reconcile incomplete visits against original logs before the next report."),p("Sites below the illustrative threshold would get a field visit to record conditions before any management change. For each flagged tag, a field lead would verify identity. Keep the original value and record evidence, reviewer and date in a change log. Unresolved cases stay flagged."),p("The analyst reports alive / assessed with its denominator, site coverage and uncertainty. Review missing maintenance logs separately. A low observed rate alone does not establish a cause."))),
 tabPanel("Methods",card("Scope and interpretation",p("One record represents one sapling. Survival here means the share recorded alive among assessed saplings at a visit. This is not a fitted time-to-event curve. Unknown care differs from none. Year 2 groups may already differ at month 12."),p("The selected month controls the cards, map, comparisons, scenarios and site queue. Trends, history checks and the selection CSV retain all visits. Unknown outcomes do not enter the main denominator."),p("Percentile 95% intervals resample sites with known outcomes, retaining selected observations together. Each replicate pools alive and assessed counts. Seed 42, 10,000 draws for visits and 2,000 per comparison. Intervals are hidden below five assessed sites. Few sites can yield unstable intervals. These intervals cannot correct systematic missingness."),p("Coordinates are generalized. Interpret spatial patterns cautiously. Species codes are primary. Expanded names are working labels from the portfolio. This snapshot is independent of the Kobo copy."),p("AI-assisted code and documentation. Original fieldwork belongs to the source research team. No affiliation with Trillion Trees.")))),
 tags$small("T. Toledo-Aceves (2026) · ",a("Tropical montane cloud forest restoration plantings",href="https://doi.org/10.5061/dryad.k98sf7mn7")," · Dryad"))
server <- function(input,output,session){
 observeEvent(input$reset,{
 for(id in c("tree","care","land")) updateSelectInput(session,id,selected="All")
 updateSelectInput(session,"month",selected="surv_2")

 })
 # reactiveVal only triggers a redraw when the downloaded data actually change.
 data <- reactiveVal(d)
 status <- reactiveVal(list(ok=TRUE,note="Dryad snapshot. KoboToolbox is not configured."))
 if(kobo_on()) observe({
  invalidateLater(kobo_cfg()$minutes*60000,session)
  r <- kobo_sync(prepare,d)
  data(r$d); status(r[c("ok","note")])
 },priority=10)
 output$source <- renderUI(div(style=paste0("margin-bottom:12px;color:",if(status()$ok)"#46625b" else "#9b2c10"),status()$note))
 z <- reactive({
 d <- data()
 req(input$tree,input$land,input$care,input$month)
 x <- d[(input$tree=="All"|d$tree==input$tree)&(input$land=="All"|d$land==input$land)&(input$care=="All"|d$care==input$care),]
 shiny::validate(shiny::need(nrow(x)>0,"No matching records. Reset filters."));x
 })
 sites <- reactive(siteTable(z(),input$month))
 visits <- reactive(history(z()))
 output$note <- renderUI({
  a <- visits()[match(input$month,vis),]
  ids <- sites()$label[sites()$assessed==0]
  div(style="padding:12px 16px;background:#fff5df;border-radius:10px;margin-bottom:15px",
   strong(if(is.na(a$low))"Interval unavailable" else sprintf("95%% site bootstrap interval %.1f–%.1f%%",a$low,a$high)),
   sprintf(" · %.1f%% assessed · %d of %d sites with data. ",100*a$assessed/nrow(z()),a$sites,nrow(sites())),
   if(length(ids))paste("No assessed records in this selection at sites",paste(ids,collapse=", ")))
 })
 output$scenario <- renderTable(scenarios(z(),input$month),digits=0)
 output$impact <- renderText({
  x<-z(); y<-x[[input$month]][x$flag]
  sprintf("Exclusion removes %d alive, %d dead and %d unknown. This can shift the estimate selectively.",sum(y==1,na.rm=TRUE),sum(y==0,na.rm=TRUE),sum(is.na(y)))
 })
 queue <- reactive({
  x<-sites()
  # Unassessed sites, then missing outcomes, then low survival (worst first), then flags.
  x<-x[order(x$assessed>0,-x$unknown,!x$low_survival,ifelse(x$low_survival,x$pct,0),-x$flags,x$label),]
  data.frame(Site=x$label,Assessed=x$assessed,Alive=x$alive,Survival=pct(x$pct),Unknown=x$unknown,Flags=x$flags,Care=x$care,Review=x$action)
 })
 output$queue <- renderTable(queue(),digits=0)
 exportQueue <- function() downloadHandler(filename=function()paste0("site_review_",input$month,".csv"),content=function(file)write.csv(data.frame(Visit=input$month,Species=input$tree,Land=input$land,CareFilter=input$care,queue()),file,row.names=FALSE))
 output$actions <- exportQueue()
 output$actions2 <- exportQueue()
 output$metrics <- renderUI({
 a <- rate(z()[[input$month]])
 tile <- function(l,v,t) div(l,tags$b(v),tags$small(t))
 div(class="metrics",tile("Survival",pct(a$pct),paste(a$assessed,"assessed")),tile("Saplings",nrow(z()),paste(nrow(sites()),"sites")),tile("Alive",a$alive,paste(a$dead,"dead")),tile("Unknown status",a$unknown,paste(sum(z()$flag),"flagged histories")))
 })
 output$visits <- renderTable({x<-visits();for(i in c("pct","low","high"))x[[i]]<-pct(x[[i]])
  names(x)<-c("Month","Assessed","Alive","Dead","Unknown","Survival","Sites","95% low","95% high");x},digits=0)
 output$trend <- renderPlotly({
 x<-visits()
 plot_ly(x,error_y=list(type="data",symmetric=FALSE,array=x$high-x$pct,arrayminus=x$pct-x$low),x=~Month,y=~pct,type="scatter",mode="lines+markers",line=list(color="#187665"),marker=list(size=11),text=~paste(alive,"/",assessed),hovertemplate="%{text} · %{y:.2f}%<extra></extra>") |> plotly::layout(xaxis=list(tickvals=c(1,12,24)),yaxis=list(title="Survival (%)",range=c(0,105)))
 })
 output$map <- renderLeaflet({
 x<-sites()
  pal<-colorNumeric(c("#50336f","#32838b","#f0ce63"),c(0,100),na.color="#737373")
  # Sites at one position are drawn as nested circles so each colour stays visible.
  pts<-do.call(rbind,lapply(split(x,paste(x$latitude,x$longitude)),function(w){
    w<-w[order(w$assessed>0,w$label),]
    info<-paste("Site",w$label,"·",pct(w$pct),"·",w$alive,"/",w$assessed,collapse="<br>")
    data.frame(lat=w$latitude,lon=w$longitude,radius=7+5*(nrow(w)-seq_len(nrow(w))),
      fill=ifelse(w$assessed==0,"#d9480f",pal(w$pct)),info=info)
  }))
  pts<-pts[order(-pts$radius),]
  leaflet(pts) |> addTiles() |> fitBounds(min(pts$lon)-.01,min(pts$lat)-.01,max(pts$lon)+.01,max(pts$lat)+.01) |>
   addCircleMarkers(lng=~lon,lat=~lat,radius=~radius,weight=1.5,color="white",fillOpacity=.95,fillColor=~fill,popup=~info) |>
   addLegend(colors=c(pal(c(0,50,100)),"#d9480f"),labels=c("0%","50%","100%","No data"),title="Survival",opacity=1) |> addScaleBar()
 })
 bars <- function(g){
  x<-compare(z(),g,input$month)
  shiny::validate(shiny::need(any(x$assessed>0),"No assessed records for this visit."))
  x<-x[order(x$pct),]
  x$label<-paste0(x$label," · n=",x$assessed)
  x$label<-factor(x$label,levels=x$label)
  plot_ly(x,x=~pct,y=~label,type="scatter",mode="markers",marker=list(color="#207663",size=10),
  error_x=list(type="data",symmetric=FALSE,array=x$high-x$pct,arrayminus=x$pct-x$low),
  text=~paste(alive,"/",assessed,"·",sites,"sites",ifelse(is.na(low),"· interval unavailable",sprintf("· 95%% interval %.1f to %.1f",low,high))),hovertemplate="%{text} · %{x:.2f}%<extra></extra>") |>
  plotly::layout(xaxis=list(range=c(-3,103),title="Survival (%)"),yaxis=list(title="",automargin=TRUE))
 }
 output$species<-renderPlotly(bars("tree"))
 output$management<-renderPlotly(bars("care"))
 output$use<-renderPlotly(bars("land"))
 scatter <- function(v,label){
 x<-sites();x<-x[x$assessed>0,];shiny::validate(shiny::need(nrow(x)>0,"No assessed sites."));x$axisvalue<-x[[v]]
 plot_ly(x,x=~axisvalue,y=~pct,type="scatter",mode="markers",marker=list(size=10,color="#177564"),text=paste("Site",x$label,"·",x$alive,"/",x$assessed),hovertemplate="%{text}<br>%{x} · %{y:.2f}%<extra></extra>") |> plotly::layout(xaxis=list(title=label),yaxis=list(title="Survival (%)",range=c(-3,103)))
 }
 output$elev<-renderPlotly(scatter("elevation","Elevation (m)"))
 output$cmd<-renderPlotly(scatter("CMD","Climate moisture deficit"))
  output$growth <- renderTable(growth(z()),digits=4)
 output$qc<-renderText(paste(sum(z()$flag),"flagged histories |",sum(z()$missing>0),"rows with missing values"))
 output$missing<-renderTable({x<-z()[1:14];data.frame(Field=names(x),Missing=colSums(is.na(x)))},digits=0)
 output$csv<-downloadHandler(filename=function()"forest_selection.csv",content=function(file)write.csv(z(),file,row.names=FALSE))
}
shinyApp(ui,server)
