-- Build the menu only on a new snapshot, an input change or navigation.
LFSOViews = {}
local V,P,F,C = LFSOViews,LFSOPanel,LFSOFinance,LFSOControls.colors
local money=P.money
local min,max,floor=math.min,math.max,math.floor
local names={cash="Cash",equipment="Equipment",building="Building",land="Land"}
local intervals={[1]="Monthly",[3]="Quarterly",[12]="Annual"}
local kinds={"cash","equipment","land","building"}
local function title(l) return names[l.kind].." #"..l.id end
local function points(v)
    local n=floor(math.abs(v)*100+0.5+1e-8)
    return (v<0 and "-" or "")..string.format("%d.%02d",floor(n/100),n%100)
end
local function signed(n) return (n>0 and "+" or "")..points(n) end
local change=P.moneyChange
local function tone(n) return n>0 and C.amber or n<0 and C.mint or C.white end
local function costTone(n) return math.abs(n)<50 and C.white or tone(n) end
local function term(n) return n==1 and "1 month" or n.." months" end
local months={"January","February","March","April","May","June","July","August","September","October","November","December"}
local function monthName(period)
    return months[(period-1)%12+1]
end
local function date(d,offset)
    if not d.period or not d.year then return offset==0 and "This month" or "In "..term(offset) end
    local period=d.period+offset
    return monthName(period).." / Year "..(d.year+floor((period-1)/12))
end
local function deadline(l,d)
    if l.deadline<=d.month then return "Recovery incomplete" end
    return "End of "..(d.period and date(d,l.deadline-d.month-1) or "this month")
end
local function due(l,d)
    if l.state~="active" then return "In default" end
    if l.past>0 then return "Overdue" end
    return date(d,l.due-d.month)
end
local function color(score)
    if score<580 then return C.red end
    if score<670 then return C.amber end
    if score<740 then return C.lime end
    if score<800 then return C.mint end
    return C.blue
end
local function gauge(u,x,y,score)
    u:line(x,y,230,"Credit score",18,C.white,"center",true)
    local angle=(score-300)*math.pi/550
    u.draws[#u.draws+1]={gauge=true,x=x+9,y=y+24,w=212,h=106,
        dx=-97*math.cos(angle),dy=97*math.sin(angle)-53}
    local first=#u.draws+1
    u:line(x+36,y+58,96,score,34,C.white,"right",true)
    u:line(x+137,y+75,60,"/ 850",15,C.muted)
    u:line(x+22,y+98,186,F.rating(score).name,19,color(score),"center",true)
    u:line(x+4,y+132,50,"300",14,C.muted)
    u:line(x+174,y+132,50,"850",14,C.muted,"right")
    -- Anchor the labels to the semicircle when the page aspect changes.
    for i=first,#u.draws do
        u.draws[i].dialX,u.draws[i].dialY=x+115,y+77
    end
end
local function row(u,x,y,w,label,value,ink,total)
    u:line(x,y,w*.55,label,19,total and C.white or C.muted,nil,total)
    u:line(x+w*.55,y,w*.45,value,total and 22 or 20,ink,"right",true)
    if not total then u:box(x,y+34,w,1,C.border) end
end
local function card(u,x,y,w,h,label,compact)
    u:surface(x,y,w,h,C.tile,C.border)
    u:line(x+21,y+(compact and 8 or 15),w-42,label,23,C.white,nil,true)
end
local function summary(u,cells,top)
    top=top or 70
    u:surface(20,top,1340,96,C.tile,C.border)
    local x=20
    for i,v in ipairs(cells) do
        local w=v[4] or 335
        if i>1 then u:box(x,top+16,1,64,C.edge) end
        u:line(x+22,top+13,w-44,v[1],18,C.muted)
        u:line(x+22,top+43,v[5] or w-44,v[2],27,v[3],nil,true)
        x=x+w
    end
end
local function creditTerms(u,x,y,w,d,limit,required)
    local rating,band=F.rating(d.score),F.nextRating(d.score)
    local label=limit and "Collateral limit" or "Annual interest rate"
    local value=(limit and rating.limit or rating.rate).."%"
    local tip="Highest credit rating reached."
    if required then
        label,value="Required credit score",required.min.." / 850   "..required.name
        tip="You need "..max(0,required.min-d.score).." more points to reach "..required.name.."."
    elseif band then
        tip="At "..band.min.." points, "..(limit and "the limit rises to "..band.limit or "the rate falls to "..band.rate).."%."
    end
    u:surface(x,y,w,96,C.inset)
    u:line(x+12,y+6,w*.44,"Credit score",16,C.muted)
    u:line(x+12,y+28,w*.44,d.score.." / 850   "..rating.name,20,color(d.score),nil,true)
    u:icon("arrow",x+w*.5-13,y+24,26,C.muted)
    u:line(x+w*.55,y+6,w*.45-12,label,16,C.muted,"right")
    u:line(x+w*.55,y+28,w*.45-12,value,21,required and color(required.min) or C.mint,"right",true)
    u:box(x+12,y+58,w-24,1,C.edge)
    u:line(x+12,y+65,w-24,tip,16,C.muted)
end
local function notice(m,label,text,risk)
    m.messages[#m.messages+1]={label,text,risk}
end
local function action(m,key,caption,fn)
    m[key]=fn
    m[key.."Text"]=caption
end
local function focus(m,id) m.focus=id end
local function open(m,page,id)
    m.page,m.focus,m.msg,m.offset=page,id,1,1
    m.pad,m.typed,m.drag=nil,nil,nil
end
local function visit(m,screen,id)
    P.screen,P.index=screen,1
    P:build()
    open(m,screen,id)
end
local function go(m,op,ref)
    P:execute(op,ref,InputAction.LFSO_SELECT)
end
local function nextBill(l,d)
    return l.past>0 and l.past or F.nextPayment(l,d.month)
end
local function selectLoan(m,l)
    if l.state=="active" and l.past==0 and not l.total then
        l.monthsLeft,l.total,l.paymentCount=F.remaining(l,P.data.month)
    end
    P.loan,P.pay,P.inc=l,min(100000,l.amount),3
    visit(m,"detail","payment")
end
local function loanForm(m,l)
    m.fromLoans=m.page=="loans" and m.loanIndex or nil
    P:beginDraft(l)
    P:build()
    open(m,"new",l and "term" or "amount")
end
local function credit(m)
    m.factor=1
    if P.data.credit then
        P.screen="credit"
        open(m,"credit","factor1")
    else P:send("report") end
end
local function tab(m,key)
    if key=="credit" then credit(m)
    elseif key=="loans" then
        m.loanIndex=1
        open(m,"loans","loan1")
    else visit(m,"home","loansLink") end
end
local function header(m,u)
    local page=m.page
    local tabs=page=="home" or page=="loans" or page=="credit"
    local captions={new=P.loan and "Refinance loan" or "New cash loan",detail="Loan details",
        collateral="Select collateral",order="Sale order",recovery="Repossession",
        offer=P.loan and "Review refinancing" or "Review cash loan",payment="Make a payment",confirm="Review payment"}
    u:box(0,0,1380,58,C.header)
    u:box(0,57,1380,1,C.border)
    if tabs then
        u:line(28,10,670,"LFSO  /  Farm finance",29,C.white,nil,true)
        local starts={25,165,273}
        local widths={115,80,158}
        for i,key in ipairs({"home","loans","credit"}) do
            local x,width=starts[i],widths[i]
            u:line(x,64,width,({"Overview","Loans","Credit report"})[i],20,key==page and C.mint or C.muted,"center",true)
            if key==page then u:box(x,93,width,3,C.mint) end
            u:field("tab"..i,x,59,width,37,function() tab(m,key) end)
        end
    else
        local label=page=="equipment" and "Available equipment" or captions[page] or "Farm finance"
        u:line(28,11,840,label..(P.loan and page~="equipment" and "   /   "..title(P.loan) or ""),27,C.white,nil,true)
    end
    local info=P.data.period and date(P.data,0) or ""
    if page=="recovery" or page=="order" then info="Loan balance    "..money(P.loan.amount)
    elseif page=="collateral" then info="Loan amount    "..money(P.amount) end
    u:line(955,16,397,info,19,C.muted,"right")
end
local function statusBar(u,label,alert,y,height)
    local ink=alert and C.red or C.mint
    u:surface(20,y,1340,height,alert and C.alert or C.green,alert and C.red or C.edge)
    u:icon(alert and "warning" or "ok",43,y+height/2-12,24,ink)
    u:line(80,y+height/2-12,1240,label,20,ink,nil,true)
end
local function overviewLink(m,u,id,x,y,label,run)
    local selected=m.focus==id
    u:surface(x,y,236,43,selected and C.active or C.tile,nil,id)
    u:line(x+14,y+9,183,label,18,C.mint,nil,true)
    u:icon("right",x+201,y+13,16,C.mint)
    u:field(id,x,y,236,43,run).framed=true
end
local function overview(m,u,d)
    local scheduled,past,available,first,eligible=0,0,0,nil,nil
    for _,l in ipairs(d.loans) do
        if l.state=="active" then
            past=past+l.past
            if l.due==d.month+1 and l.due<=l.maturity then
                scheduled=scheduled+F.nextPayment(l,d.month)
            end
            if l.remaining and F.durations[l.kind][1]<=l.remaining+24 then eligible=eligible or l end
        elseif not first or first.state~="settling" then first=l end
    end
    available=d.overview.resale
    local rating=F.rating(d.score)
    local top=108
    if not first then
        statusBar(u,past>0 and "Overdue     "..money(past) or "All payments current",past>0,108,48)
        top=168
    end
    local payoff=0
    for _,l in ipairs(d.loans) do
        if l.state=="settling" then payoff=payoff+l.amount end
    end
    local balance=d.cash-scheduled-past-payoff
    u:surface(20,top,1340,170,C.tile,C.border)
    u:line(45,top+37,310,"Cash after payments",21,C.white,nil,true)
    u:line(45,top+68,316,money(balance),43,balance<0 and C.red or C.mint,nil,true)
    if first and first.state=="settling" then u:line(45,top+125,300,"Includes full payoff",17,C.muted) end
    for _,x in ipairs({376,700,978}) do u:box(x,top+22,1,126,C.edge) end
    u:line(401,top+17,268,"Available cash",18,C.muted)
    u:line(401,top+40,268,money(d.cash),24,C.white,nil,true)
    u:line(401,top+89,268,"Total loan balance",18,C.muted)
    u:line(401,top+112,268,d.overview.balance,24,C.white,nil,true)
    gauge(u,725,top+10,d.score)
    u:field("report",710,top+4,255,162,function() credit(m) end)
    u:line(1004,top+19,323,"Credit terms",22,C.white,nil,true)
    row(u,1004,top+63,330,"Annual interest rate",rating.rate.."%",C.mint)
    row(u,1004,top+107,330,"Collateral limit",rating.limit.."%",C.mint)
    local start=top+184
    local height=647-start
    card(u,20,start,661,height,"Payment summary")
    card(u,697,start,663,height,"Borrowing capacity")
    local gap=first and 60 or 51
    row(u,42,start+61,616,"Scheduled this month",money(scheduled))
    if payoff>0 then
        local offset=past>0 and 80 or gap
        if past>0 then row(u,42,start+101,616,"Overdue",money(past),C.red) end
        row(u,42,start+61+offset,616,"Full payoff for pending sales",money(payoff),C.red)
        row(u,42,start+61+gap*2,616,"Total with full payoff",money(payoff+past+scheduled),C.white,true)
    else
        row(u,42,start+61+gap,616,"Overdue",money(past),past>0 and C.red or C.white)
        row(u,42,start+61+2*gap,616,"Due this month",money(past+scheduled),C.mint,true)
    end
    row(u,719,start+61,619,"Available equipment",money(available))
    row(u,719,start+61+gap,619,"Collateral limit",rating.limit.."% of resale value")
    row(u,719,start+61+2*gap,619,"Max Available Loan",first and "Unavailable" or P.loanLimit(F.capacity(d.score,available)),first and C.red or C.mint,true)
    overviewLink(m,u,"loansLink",36,585,"View loans",function() tab(m,"loans") end)
    overviewLink(m,u,"equipmentLink",713,585,"View equipment",function()
        m.equipment={}
        for i,item in ipairs(d.items) do
            if item.lock==0 then m.equipment[#m.equipment+1]=i end
        end
        m.asset=1
        open(m,"equipment","asset1")
    end)
    if first then
        for _,l in ipairs(d.loans) do
            if l.state=="settling" then
                local text=l.deadline>d.month and "Pay "..money(l.amount).." on "..title(l).." before the "..deadline(l,d):gsub("^End","end").." to stop repossession."
                    or title(l).." recovery is incomplete. The server will retry at month-end."
                notice(m,"Loan in default",text,true)
            end
        end
        for _,l in ipairs(d.loans) do
            if l.state=="shortfall" then notice(m,"Loan in default",title(l).." has an unpaid balance of "..money(l.amount)..".",true) end
        end
        notice(m,"New loans","You cannot borrow while a loan is in default.")
        action(m,"primary",first.state=="settling" and "View repossession" or "View loan",function()
            selectLoan(m,first)
            if first.state=="settling" then visit(m,"recovery","asset1") end
        end)
    else
        action(m,"primary","New cash loan",function() loanForm(m) end)
        if eligible then notice(m,"Refinancing",title(eligible).." can be refinanced. Check the fee and remaining cost.") end
    end
    if d.message and d.message~="" then notice(m,"Farm finance",d.message) end
    local nextBand=F.nextRating(d.score)
    notice(m,"Credit score",nextBand and ("At "..nextBand.min.." points, new loans have a "..nextBand.rate..
        "% annual rate and a "..nextBand.limit.."% collateral limit. Existing rates stay fixed.") or
        "Your rating gives you the lowest rate and highest collateral limit for new loans.")
end
local function scrollTo(m,index,count,limit)
    m.offset=max(1,min(m.offset or 1,max(1,count-limit+1)))
    if count==0 then return end
    if index<m.offset then m.offset=index elseif index>=m.offset+limit then m.offset=index-limit+1 end
end
local function track(u,x,y,h,offset,n,limit,jump)
    if n<=limit then return end
    u.track={x=x,y=y,h=h,jump=function(t) jump(min(n,floor(t*n)+1)) end}
    u:box(x,y,7,h,C.bg)
    u:box(x,y+h*(offset-1)/n,7,h*limit/n,C.mint)
end
local function loans(m,u,d)
    local n=#d.loans
    local dueNow,late=0,0
    for _,l in ipairs(d.loans) do
        if l.state=="active" then
            late=late+l.past
            if l.due==d.month+1 then dueNow=dueNow+F.nextPayment(l,d.month) end
        end
    end
    local status=d.blocked and "Loan in default" or late>0 and "Overdue     "..money(late) or "All payments current"
    statusBar(u,status,d.blocked or late>0,106,39)
    summary(u,{{"Active loans",n,nil,293},{"Total loan balance",d.overview.balance,nil,355},
        {"Due this month",money(dueNow+late),nil,330},{"Available cash",money(d.cash),C.mint,362}},153)
    u:surface(20,259,1340,392,C.tile,C.border)
    local xs={42,260,459,735,900,1110,1332}
    for j,text in ipairs({"Loan","Payment frequency","Next due date","Annual rate","Next payment","Loan balance"}) do
        u:line(xs[j],271,xs[j+1]-xs[j]-16,text,18,C.muted,j>=4 and "right" or "left")
    end
    if n==0 then u:line(43,328,870,"No outstanding loans",22) end
    m.loanIndex=min(n,m.loanIndex or 1)
    scrollTo(m,m.loanIndex,n,5)
    if n>0 then u:line(115,201,175,"Showing "..m.offset.."–"..min(n,m.offset+4).." of "..n,16,C.muted) end
    for i=m.offset,min(n,m.offset+4) do
        local l=d.loans[i]
        local y=304+(i-m.offset)*67
        local ink=(l.state~="active" or l.past>0) and C.red or C.white
        if m.focus=="loan"..i then u:surface(35,y,1297,65,C.green) end
        u:box(35,y,1297,1,C.edge)
        for j,text in ipairs({title(l),intervals[l.step],due(l,d),l.rate.."%",l.state=="active" and money(nextBill(l,d)) or "—",money(l.amount)}) do
            u:line(xs[j],y+20,xs[j+1]-xs[j]-16,text,20,j==3 and ink or C.white,j>=4 and "right" or "left",j==1 or j>=5)
        end
        local field=u:field("loan"..i,35,y,1297,65,function() m.loanIndex=i selectLoan(m,l) end,nil,function(step)
            m.loanIndex=max(1,min(n,i+step))
            focus(m,"loan"..m.loanIndex)
        end)
        field.group,field.current="loans","loan"..m.loanIndex
    end
    track(u,1341,304,333,m.offset,n,5,function(i)
        m.loanIndex,m.focus=i,"loan"..i
    end)
    notice(m,"Loan details","Select a loan to view its payments, collateral and refinancing options.")
    notice(m,"Payments","The next payment includes interest. The last payment clears the balance.")
    if not d.blocked then action(m,"primary","New cash loan",function() loanForm(m) end) end
    local current=d.loans[m.loanIndex]
    if current and current.state~="settling" then
        action(m,"secondary","Make a payment",function()
            selectLoan(m,current)
            m.lastScreen,m.prevPay="detail",nil
            P.pay=min(100000,current.amount,max(0,d.cash))
            open(m,"payment","pay")
        end)
    end
end
local factors={"Payment history","Debt-to-asset ratio","Credit history length","Credit mix","Recent agreements"}
local weights={40,30,15,5,10}
local function report(m,u,d)
    local r=d.credit
    local s=r.snapshot
    local band=F.rating(d.score)
    local nextBand=F.nextRating(d.score)
    u:surface(20,107,1340,160,C.tile,C.border)
    gauge(u,52,112,d.score)
    u:line(330,123,390,"Current credit terms",23,C.white,nil,true)
    row(u,330,165,410,"Annual interest rate",band.rate.."%")
    row(u,330,211,410,"Collateral limit",band.limit.."%")
    u:line(819,123,486,"Next rating",23,C.white,nil,true)
    if nextBand then
        row(u,819,165,500,nextBand.name,nextBand.min.." points",color(nextBand.min))
        row(u,819,211,500,"Points needed",nextBand.min-d.score)
    else u:line(819,157,460,"Highest rating reached",22,C.mint) end
    if not s then notice(m,"Credit report","The first breakdown will be available at month-end.") return end
    if not r.points then r.points=F.points(s) end
    local k=m.factor or 1
    if m.lastFactor~=k then m.msg,m.lastFactor=1,k end
    card(u,20,278,689,374,"Credit factors",true)
    u:box(34,317,661,34,C.inset)
    u:line(48,322,280,"Factor",17,C.muted)
    u:line(381,322,95,"Weight",17,C.muted,"right")
    u:line(488,322,188,"Credit points",17,C.muted,"right")
    local total=0
    for i,name in ipairs(factors) do
        local y=354+(i-1)*57
        total=total+r.points[i]
        u:box(34,y,661,55,k==i and C.green or C.tile)
        u:line(48,y+15,325,name,19)
        u:line(381,y+15,95,weights[i].."%",19,C.muted,"right")
        u:line(488,y+15,188,points(r.points[i]),20,k==i and C.mint or C.white,"right")
        u:field("factor"..i,34,y,661,55,function() m.factor=i end)
    end
    card(u,725,278,635,374,factors[k],true)
    local x,w=746,591
    local calculation="The five factors add "..points(total).." points to the base score of 300. The total rounds to "..d.score.."."
    if k==1 then
        u:line(1100,288,228,(d.period and "Year " or "Finance year ")..r.year,19,C.muted,"right")
        local n=#r.rows+1
        local function historyRow(y,month,id,label,value,ink)
            u:line(x,y,105,month,16,C.muted)
            u:line(x+115,y,61,id,16)
            u:line(x+188,y,250,label,17)
            u:line(x+446,y,123,value,17,ink,"right")
        end
        historyRow(319,"Month","Loan","Event","Points",C.muted)
        m.history=max(1,min(m.history or 1,max(1,n-5)))
        for i=m.history,min(n,m.history+5) do
            local y=350+(i-m.history)*32
            if i==1 then historyRow(y,"","","Carryover",points(r.carry*2.2))
            else
                local e=r.rows[i-1]
                historyRow(y,d.period and monthName(e.month) or e.month,e.loan and "#"..e.loan or "",e.event,signed(e.change*2.2),tone(-e.change))
            end
        end
        if n==1 then
            u:line(x,444,w,"No payments recorded this year.",18,C.muted,"center")
        elseif n>6 then
            track(u,1327,346,192,m.history,n,6,function(i)
                m.history,m.focus=i,"history"
            end)
            u:field("history",738,344,598,196,nil,nil,function(step) m.history=m.history+step end)
        end
        local net=(s.history-r.carry)*2.2
        row(u,x,550,w,"Net change this year",signed(net),tone(-net))
        notice(m,"Payment history","Carryover was "..points(r.carry*2.2).." points. Payment history updates at the end of each month.")
        if n>6 then notice(m,"History","Move focus to the event list to scroll through this year’s payments.") end
    elseif k==2 then
        row(u,x,337,w,"Total debt",money(s.debt))
        row(u,x,394,w,"Total asset value",money(s.assets))
        row(u,x,451,w,"Debt-to-asset ratio",s.assets>0 and points(s.debt/s.assets) or "—")
        u:box(x,508,w,73,C.inset)
        u:line(x+12,518,w-24,"Divide total debt by total asset value.",18,C.muted)
        u:line(x+12,547,w-24,"A lower ratio can increase your credit score.",18,C.muted)
        notice(m,"Credit score",calculation)
    elseif k==3 then
        u:line(1087,288,250,floor(s.age/12).." years   "..(s.age%12).." months",19,C.muted,"right")
        u:line(x,330,228,"Points accrued",19)
        u:box(788,397,508,8,C.edge)
        u:box(788,397,508*s.age/120,8,C.mint)
        for i=0,10 do u:box(788+50.8*i,392,2,18,C.white) end
        local pointer=788+508*s.age/120
        u:box(pointer-40,354,80,30,C.mint)
        u:line(pointer-40,357,80,points(r.points[k]),18,C.bg,"center")
        u:box(pointer-1,384,3,26,C.mint)
        for i,v in ipairs({"0.00","41.25","82.50"}) do
            local at=743+(i-1)*254
            u:line(at,413,90,v,17,C.white,"center")
            u:line(at,435,90,((i-1)*5).." years",15,C.muted,"center")
        end
        row(u,x,465,w,"Points per year",points(8.25))
        row(u,x,507,w,"Time to maximum",term(120-s.age))
        row(u,x,549,w,"Points available",points(82.5-r.points[k]))
        notice(m,"Credit history","Credit history grows each month, even without a loan. It reaches its maximum at 10 years.")
    elseif k==4 then
        local count=0
        u:line(x,318,224,"Loan type",17,C.muted)
        u:line(x+238,318,185,"Credit",17,C.muted)
        u:line(x+426,318,165,"Points earned",17,C.muted,"right")
        for i,kind in ipairs(kinds) do
            local y=352+(i-1)*45
            local used=s.mix[kind]
            if used then count=count+1 end
            u:line(x,y,224,kind=="cash" and "Cash loan" or names[kind].." financing",19)
            local ink=used and C.mint or C.muted
            u:icon(used and "ok" or "dash",x+233,y+1,21,ink)
            u:line(x+263,y,159,used and "Earned" or "Not earned",19,ink)
            u:line(x+426,y,165,points(used and 6.875 or 0),19,C.white,"right")
        end
        row(u,x,545,w,"Loan types used",count.." of 4")
        notice(m,"Credit mix","You earn points once per loan type. You keep the points after you pay off the loan.")
    else
        u:line(1089,288,244,(s.recent>=16 and "16+" or s.recent).." in the last 12 months",18,C.muted,"right")
        for i=1,16 do
            local left=x+(i>8 and 303 or 0)
            local y=351+((i-1)%8)*30
            if i==1 or i==9 then
                u:line(left,317,152,"Agreements",17,C.muted)
                u:line(left+164,317,119,"Points lost",17,C.muted,"right")
            end
            local here=i==max(s.recent,1)
            if here then u:box(left-4,y-4,292,29,C.green) end
            u:line(left,y,52,i==1 and "0–1" or i==16 and "16+" or i,17)
            if here then u:line(left+55,y,101,"Your farm",17,C.mint) end
            u:line(left+164,y,119,points(.55*F.recentLoss(i)),17,C.white,"right")
        end
        notice(m,"Points lost","The first agreement costs no points. Agreements 2–6 cost 5.50 each. Each later agreement costs 2.75, up to 55.00.")
        notice(m,"Recent agreements","Refinancing counts as a new agreement for 12 months.")
    end
    if k~=2 then notice(m,"Credit score",calculation) end
    notice(m,"Credit terms","Your rating sets a "..band.rate.."% annual rate and a "..band.limit.."% collateral limit for new loans.")
    if nextBand then
        notice(m,"Next rating","At "..nextBand.min.." points, the rate falls to "..nextBand.rate.."% and the collateral limit rises to "..nextBand.limit.."%.")
    end
    notice(m,"Credit updates","New agreements and payments affect your score at month-end.")
    row(u,x,607,w,"Points contributed",points(r.points[k]).." of "..points(weights[k]*5.5),C.mint)
end

local function comparison(u,left,right)
    u:box(711,237,634,48,C.inset)
    u:line(958,249,181,left,18,C.muted,"right")
    u:line(1148,249,183,right,18,C.muted,"right")
end
local function pair(u,y,label,before,after)
    u:line(720,y,233,label,18,C.muted)
    u:line(958,y,181,before,19,C.white,"right")
    u:line(1148,y,183,after,19,C.white,"right",true)
    u:box(720,y+30,611,1,C.edge)
end
local function paymentChange(old,amount,step)
    local current=nextBill(old,P.data)
    if step==old.step then return amount-current end
    return floor(amount/step-current/old.step+.5)
end
local function funding(m,u,d)
    local old=P.loan
    local rating=F.rating(d.score)
    local months=P.terms[P.term]
    local step=({1,3,12})[P.step]
    local amount=P.amount
    local payment,interest=F.terms(amount,rating.rate,months,step)
    local fee=old and 100000+floor(amount/50+.5) or 0
    local cap=V.capacity()
    local ok=P:canReview()
    if old then
        local net=amount+interest+fee-old.total
        local diff=paymentChange(old,payment,step)
        local interval=old.step==step and intervals[step] or "Monthly"
        summary(u,{{"Current "..intervals[old.step]:lower().." payment",money(nextBill(old,d)),nil,293},
            {"New "..intervals[step]:lower().." payment",money(payment),nil,429,196},
            {"Net Loan Cost",change(net),costTone(net),258},{"Cash after refinancing",money(d.cash-fee),nil,360}})
        local unit=interval=="Monthly" and "month" or interval=="Quarterly" and "quarter" or "year"
        u:line(550,121,169,change(diff).." / "..unit,17,costTone(diff),"right")
    else
        summary(u,{{"Available cash",money(d.cash),nil,313},{"New "..intervals[step]:lower().." payment",money(payment),nil,350},
            {"First payment due",date(d,step),nil,368},{"Cash after loan",money(d.cash+amount),C.mint,309}})
    end
    card(u,20,183,660,470,"Loan settings")
    card(u,697,183,663,470,"Loan costs")
    local function selector(id,label,value,y,op)
        local function adjust(delta)
            P:execute(op,nil,delta<0 and InputAction.LFSO_LEFT or InputAction.LFSO_RIGHT)
        end
        u:surface(40,y,618,57,C.inset,C.border,id)
        u:line(56,y+16,304,label,19)
        u:icon("left",387,y+18,20,C.mint)
        u:line(412,y+16,193,value,20,C.mint,"center",true)
        u:icon("right",610,y+18,20,C.mint)
        local field=u:field(id,40,y,618,57,nil,adjust)
        field.split,field.framed=509,true
    end
    creditTerms(u,42,237,614,d,false)
    if old then row(u,42,356,614,"Loan balance",money(amount))
    else V.amountField(m,u,40,343,618,"Loan amount",amount) end
    selector("term","Loan term",months==12 and "1 year" or floor(months/12).." years",407,"term")
    selector("frequency","Payment frequency",intervals[step],471,"step")
    local function selectItems()
        m.priorOrder,m.priorChecked={},{}
        for i,v in ipairs(P.order) do m.priorOrder[i]=v end
        for k,v in pairs(P.checked) do m.priorChecked[k]=v end
        m.asset=1
        open(m,"collateral","asset1")
    end
    u:field("collateral",40,535,618,52,selectItems)
    row(u,52,544,590,"Items selected for collateral",#P.selected)
    if old then
        comparison(u,"Current loan","New loan")
        pair(u,294,"Loan balance",money(old.amount),money(amount))
        pair(u,342,"Annual interest rate",old.rate.."%",rating.rate.."%")
        pair(u,390,"Time to payoff",term(old.monthsLeft),term(months))
        pair(u,438,"Payments remaining",old.paymentCount,floor(months/step))
        pair(u,486,"Remaining interest",money(old.total-old.amount),money(interest))
        pair(u,534,"Cash fee",money(0),money(fee))
        pair(u,582,"Total cost from today",money(old.total),money(amount+interest+fee))
    else
        u:box(711,237,634,48,C.inset)
        u:line(1148,249,183,"New loan",18,C.muted,"right")
        row(u,720,294,611,"Loan amount",money(amount))
        row(u,720,342,611,"Annual interest rate",rating.rate.."%")
        row(u,720,390,611,"Time to payoff",term(months))
        row(u,720,438,611,"Number of payments",floor(months/step))
        row(u,720,486,611,"Total interest",money(interest))
        row(u,720,534,611,"Early repayment fee",money(0))
        row(u,720,582,611,"Total repayment",money(amount+interest),C.mint,true)
    end
    local ink=#P.selected==0 and C.amber or cap<amount and C.red or C.mint
    local x,y=42,605
    u:line(x,y,347,old and "Collateral value" or "Max Available Loan",22,ink)
    u:line(x+351,y-3,264,#P.selected==0 and "—" or (old and money(cap) or P.loanLimit(cap)),25,ink,"right",true)
    if #P.selected==0 then notice(m,"Collateral required","Select equipment before you review the loan.","warning")
    elseif cap<amount then notice(m,"Insufficient collateral","Select more equipment or reduce the loan amount.",true)
    elseif old and fee>d.cash then notice(m,"Insufficient cash","The farm must pay the refinancing fee in full.",true) end
    notice(m,"Credit score","Your rating sets the "..rating.rate.."% annual rate and the "..rating.limit.."% collateral limit.")
    if old then
        local net=amount+interest+fee-old.total
        local delta=net==0 and "The total cost is unchanged." or
            math.abs(net)<50 and "The change in total cost is less than one unit." or
            "You pay "..money(math.abs(net))..(net>0 and " more" or " less").." over the full term."
        notice(m,"Net Loan Cost",delta.." The new total includes the "..money(fee).." cash fee.",net>0 and "warning")
        if step~=old.step then
            notice(m,"Payment change","Monthly amounts for comparison    Current "..money(floor(nextBill(old,d)/old.step+.5)).."    New "..money(floor(payment/step+.5)))
        end
    end
    notice(m,"Collateral","The loan limit equals the selected resale value times your credit limit percentage.")
    action(m,"primary",old and "Review refinancing" or "Review loan",ok and function()
        if old then m.underlay=u.draws end
        go(m,"quote")
    end or nil)
    action(m,"secondary","Select collateral",selectItems)
end
function V.capacity()
    return F.capacity(P.data.score,P.resale),P.resale
end

local function assets(m,u,d)
    local l=P.loan
    local recovery=m.page=="recovery"
    local order=m.page=="order"
    local readOnly=m.page=="equipment"
    local list=readOnly and m.equipment or P.order
    local count=recovery and #l.items or #list
    local current=min(count,m.asset or 1)
    local limit=5
    scrollTo(m,current,count,limit)
    card(u,20,70,799,583,(readOnly or m.page=="collateral") and "Available equipment" or "Collateral")
    u:line(554,88,240,count==0 and "0 items" or m.offset.."–"..min(count,m.offset+limit-1).." of "..count,18,C.muted,"right")
    u:surface(35,120,753,53,C.inset)
    if not readOnly then u:line(38,135,112,"Sale order",17,C.muted,"center") end
    u:line(329,135,260,"Equipment",17,C.muted)
    u:line(601,135,175,"Resale value",17,C.muted,"right")
    local stride=85
    local ranked,proceeds,marked=0,0,0
    for i=recovery and 1 or m.offset,recovery and count or min(count,m.offset+limit-1) do
        local idx=not recovery and list[i] or nil
        local key
        if order then key=l.items[idx] elseif recovery then key=l.items[i] else key=d.items[idx].key end
        local item=P.byKey[key]
        local value=item and item.value
        local selected=order or recovery or (not readOnly and P.checked[idx])
        local risk=recovery and proceeds<l.amount
        if risk then proceeds,marked=proceeds+(value or 0),marked+1 end
        if selected then ranked=(order or recovery) and i or P.selectionRank[idx] end
        if i>=m.offset and i<m.offset+limit then
            local y=175+(i-m.offset)*stride
            local colorName=risk and C.red or selected and not recovery and C.mint or C.muted
            if selected and (not recovery or risk) then
                u:surface(35,y,753,stride-3,risk and C.alert or C.green)
            end
            if risk then u:box(35,y,5,stride-3,C.red) end
            u:box(42,y+stride-2,740,1,C.border)
            u:line(55,y+29,78,selected and ranked or "",20,colorName,"center",true)
            if risk then
                u:icon("lock",156,y+27,28,C.red)
            elseif not order and not recovery and not readOnly then
                u:icon(selected and "checked" or "unchecked",156,y+27,28,colorName)
            end
            if selected and not m.gamepad and not recovery then u:icon("drag",115,y+29,24,C.muted) end
            u:equipment(204,y+7,item,risk and C.red or selected and not recovery and C.selected or C.frame)
            u:line(329,y+29,261,item and item.name or "Unavailable",19,risk and C.red or selected and not recovery and C.mint or C.white)
            u:line(595,y+29,180,value and money(value) or "—",19,C.white,"right",true)
            local function choose()
                m.asset=i
                if not recovery and not order and not readOnly then go(m,"item",idx) end
            end
            local f=u:field("asset"..i,35,y,753,stride-3,choose,nil,function(step)
                m.asset=min(count,max(1,i+step))
                focus(m,"asset"..m.asset)
            end)
            f.group,f.current="assets","asset"..current
            f.asset=i
            f.drag=selected and not recovery
        end
    end
    track(u,796,175,limit*stride-3,m.offset,count,limit,function(i)
        m.asset,m.focus=i,"asset"..i
    end)
    if count==0 then u:line(49,228,680,"No eligible equipment",21,C.muted) end
    if readOnly then
        card(u,835,70,525,583,"Borrowing capacity")
        row(u,857,146,479,"Available items",count)
        row(u,857,217,479,"Total resale value",d.overview.available)
        creditTerms(u,857,294,479,d,true)
        row(u,857,450,479,"Max Available Loan",d.blocked and "Unavailable" or P.loanLimit(F.capacity(d.score,d.overview.resale)))
        notice(m,"Available equipment","Only eligible equipment without an existing loan is listed.")
    elseif recovery then
        u:icon("lock",43,612,25,C.red)
        u:line(76,615,710,"Collateral marked for repossession     "..marked.." of "..count,20,C.red)
        card(u,835,70,525,273,"Repossession summary")
        row(u,857,145,479,"Repossession",deadline(l,d),C.red)
        row(u,857,206,479,"Estimated sale proceeds",money(proceeds))
        row(u,857,267,479,"Estimated cash returned",money(max(0,proceeds-l.amount)),C.mint)
        card(u,835,359,525,294,"Pay in full to cancel repossession")
        row(u,857,432,479,"Available cash",money(d.cash))
        row(u,857,494,479,"Full payoff amount",money(l.amount))
        row(u,857,556,479,"Cash after payoff",money(d.cash-l.amount),d.cash<l.amount and C.red or C.mint)
        notice(m,"Risk of cargo loss","Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses.",true)
        notice(m,"Repossession",deadline(l,d)..". Pay the full balance before the sale to stop repossession.")
        notice(m,"Full payment","Full payment releases the collateral. The default stays on your credit record.")
        action(m,"primary","Pay in full",d.cash>=l.amount and function()
            m.underlay=u.draws
            P.pay=l.amount
            visit(m,"confirm","back")
        end or nil)
    elseif order then
        card(u,835,70,525,583,"Sale order")
        row(u,857,150,479,"Collateral items",count)
        row(u,857,215,479,"Loan balance",money(l.amount))
        action(m,"primary","Save order",function() go(m,"saveorder") end)
    else
        local cap,resale=V.capacity()
        card(u,835,70,525,583,"Collateral summary")
        row(u,857,150,479,"Items selected for collateral",#P.selected)
        row(u,857,222,479,"Total resale value",money(resale))
        creditTerms(u,857,289,479,d,true)
        local ink=#P.selected==0 and C.amber or cap<P.amount and C.red or C.mint
        u:line(857,432,286,P.loan and "Collateral value" or "Max Available Loan",20,ink,nil,true)
        local displayedCap=P.loan and money(cap) or P.loanLimit(cap)
        u:line(1133,427,203,#P.selected==0 and "—" or displayedCap,26,ink,"right",true)
        u:box(857,483,479,1,C.edge)
        u:line(857,507,126,"Calculation",18,C.muted)
        u:line(985,507,351,#P.selected==0 and "—" or
            money(resale).." × "..F.rating(d.score).limit.."% → "..displayedCap,19,C.white,"right",true)
        if #P.selected==0 then notice(m,"Collateral required","Select equipment before you review the loan.","warning")
        elseif cap<P.amount then notice(m,"Insufficient collateral","Select more equipment or reduce the loan amount.",true) end
        action(m,"primary","Use selection",function() open(m,"new","collateral") end)
    end
    if not recovery and not readOnly then
        if #P.selected>=128 and not order then notice(m,"Collateral","You can select up to 128 items.",true) end
        notice(m,"Sale order","If the farm defaults, item 1 sells first. Move an item to change the sale order.")
        if not order then
            notice(m,"Credit score","Your rating sets the collateral limit at "..F.rating(d.score).limit.."% of the selected resale value.")
        end
    end
end

local function detail(m,u,d)
    local l=P.loan
    local active=l.state=="active"
    local recovery=l.state=="settling"
    summary(u,{{"Loan balance",money(l.amount),nil,309},{l.past>0 and "Overdue" or intervals[l.step].." payment",active and money(nextBill(l,d)) or "—",nil,337},
        {"Next due date",due(l,d),active and l.past==0 and C.white or C.red,375},{"Available cash",money(d.cash),C.mint,319}})
    card(u,20,183,661,470,recovery and "Repossession" or "Refinancing")
    card(u,697,183,663,470,"Current loan")
    local function payment()
        m.prevPay=nil
        P.pay=min(100000,l.amount,max(0,d.cash))
        open(m,"payment","pay")
    end
    if recovery then
        row(u,43,260,615,"Repossession",deadline(l,d),C.red)
        row(u,43,332,615,"Full payoff amount",money(l.amount))
        action(m,"primary","View repossession",function() m.asset=1 visit(m,"recovery","asset1") end)
        notice(m,"Loan in default","Pay the full balance to stop repossession.",true)
    else
        local can=l.remaining and F.durations[l.kind][1]<=l.remaining+24 and not d.blocked
        local band=active and not can and not d.blocked and not l.oldest and not l.remaining and F.nextRating(l.highest)
        u:line(448,202,209,can and "Available" or "Unavailable",19,can and C.mint or C.amber,"right")
        if not can then
            u:icon("lock",493,199,23,C.amber)
        end
        if can or band then creditTerms(u,43,235,615,d,false,band)
        else
            row(u,43,249,615,"Credit score",d.score.." / 850   "..F.rating(d.score).name,color(d.score))
            row(u,43,294,615,"New annual interest rate","—")
        end
        local terms={}
        if can then
            for _,n in ipairs(F.durations[l.kind]) do
                if n<=l.remaining+24 then terms[#terms+1]=n end
            end
        end
        local frequencies=can and (terms[#terms]>=24 and "Monthly, quarterly or annual" or "Monthly or quarterly")
        local percentage=floor(l.amount/50+.5)
        row(u,43,345,615,"Available loan terms",can and table.concat(terms,", ").." months" or "—")
        row(u,43,390,615,"Payment frequency",frequencies or "—")
        row(u,43,435,615,"Base fee",can and money(100000) or "—")
        row(u,43,480,615,"2% of the loan balance",can and money(percentage) or "—")
        row(u,43,525,615,"Cash fee",can and money(100000+percentage) or "—",can and C.white or C.muted)
        if can then
            action(m,"primary","Refinance loan",function() loanForm(m,l) end)
            notice(m,"Refinancing","Compare the new cost with the cost of the remaining payments before you accept.")
        elseif not active then notice(m,"Loan in default","Pay the remaining debt to restore access to new loans.",true)
        elseif d.blocked then notice(m,"Refinancing","Clear the default balance before refinancing.")
        elseif l.oldest then notice(m,"Overdue","Pay the overdue amount to bring the loan up to date.",true)
        elseif l.remaining then notice(m,"Refinancing","No available term fits the remaining time plus 24 months.")
        else
            local band=F.nextRating(l.highest)
            notice(m,"Refinancing",band and ("Reach "..band.name.." at "..band.min.." points. You need "..(band.min-d.score).." more points.") or "This loan has already reached the highest rating.")
        end
        if not can then
            action(m,"primary","Refinance loan",nil)
        else
            notice(m,"Loan terms","Annual payments require a term of at least 24 months.")
            notice(m,"Cash fee","Pay the base fee and 2% of the loan balance when you accept refinancing.")
        end
        action(m,"secondary","Make a payment",payment)
    end
    if active and #l.items>1 then
        u:button("order",43,578,390,54,"Change sale order",function()
            m.asset=1
            go(m,"order")
        end)
    end
    row(u,719,241,617,"Payment status",l.state~="active" and "In default" or l.past>0 and "Overdue" or "Current")
    row(u,719,286,617,"Time to payoff",l.monthsLeft and term(l.monthsLeft) or "—")
    row(u,719,331,617,"Payments remaining",l.paymentCount or "—")
    row(u,719,376,617,"Final payment date",l.monthsLeft and date(d,l.monthsLeft) or "—")
    row(u,719,421,617,"Collateral",#l.items==1 and "1 item" or #l.items.." items")
    row(u,719,466,617,"Annual interest rate",l.rate.."%")
    row(u,719,511,617,"Early repayment fee",money(0))
    row(u,719,556,617,"Remaining interest",l.total and money(l.total-l.amount) or "—")
    row(u,719,601,617,"Total remaining repayment",l.total and money(l.total) or "—")
    if l.total then
        notice(m,"Repayment",money(l.total).." includes the "..money(l.amount).." balance and "..money(l.total-l.amount).." in interest.")
    end
end

local function dialog(m,u,label,message,left,extra)
    u:beginModal(m.underlay,146,36,1088,658)
    u:surface(146,36,1088,658,C.bg,C.edge)
    u:box(149,41,1082,56,C.header)
    u:line(171,51,990,label.."   /   "..title(P.loan),25,C.white,nil,true)
    local refi=m.page=="offer"
    u:surface(166,110,1048,94,refi and C.caution or C.info,C.border)
    u:line(183,120,1000,refi and "!   Credit score" or (P.pay==P.loan.amount and "Full payment" or "Payment details"),18,refi and C.amber or C.blue)
    u:line(183,148,1016,message,19)
    if extra then u:line(183,176,1016,extra,17,C.amber) end
    u:surface(166,218,514,240,C.tile,C.border)
    u:surface(700,218,514,240,C.tile,C.border)
    u:line(185,228,474,left,20,C.mint)
    u:line(719,228,474,"Cash today",20,C.mint)
    m.modal=true
end

local function confirmActions(m,u)
    u:box(147,596,1086,97,C.footer)
    u:box(147,596,1086,1,C.border)
    u:button("acceptDialog",642,618,367,54,(m.gamepad and "" or "Ctrl+Enter    ")..m.primaryText,
        m.primary,true,m.gamepad and "Y" or nil)
    u:button("back",1036,618,178,54,m.gamepad and "Back" or "Esc    Back",function() V.back(m) end,
        false,m.gamepad and "B" or nil)
    if not u.byId[m.focus] then m.focus="back" end
end

-- A manually entered whole amount can look identical to a fractional payoff.
-- Keep the typed amount exact. Only the payoff action selects the full balance.
local function nearPayoff(amount,debt)
    return amount>0 and amount~=debt and P.wholeUnits(amount)==P.wholeUnits(debt)
end

local function payment(m,u,d)
    local l=P.loan
    local full=P.pay==l.amount
    local valid=P.pay>0 and P.pay<=min(l.amount,d.cash)
        and (full or l.state~="settling" and P.pay<l.principal+l.billed)
    local left,interest,count,nextInterest
    if l.total and valid then
        local nextLoan={principal=max(0,l.principal-P.pay),rate=l.rate,payment=l.payment,
            accrual=l.accrual,due=l.due,maturity=l.maturity,step=l.step}
        local total
        left,total,count=F.remaining(nextLoan,d.month)
        interest=l.total-P.pay-total
        nextInterest=total-(l.amount-P.pay)
    end
    local msg
    if P.pay>d.cash then msg="Insufficient cash."
    elseif nearPayoff(P.pay,l.amount) then
        msg=m.page=="confirm" and "A balance will remain after this payment." or
            "To close the loan, select “Use payoff amount”."
    elseif not valid then msg="Check the available cash, payment amount and full payoff amount."
    elseif full then msg=l.state=="settling" and "Payment cancels repossession. The default stays on your record." or
        (#l.items>0 and "Full payment closes the loan and releases all collateral." or "Full payment closes the loan.")
    elseif l.past>0 then msg="Payments clear the oldest unpaid installment first."
    elseif l.state=="active" then
        local nextAmount=F.nextPayment({state="active",past=0,principal=l.principal-P.pay,accrual=l.accrual,
            rate=l.rate,due=l.due,maturity=l.maturity,payment=l.payment},d.month)
        msg="The next payment of "..money(nextAmount).." is due "..
            (d.period and date(d,l.due-d.month) or "in "..term(l.due-d.month)).."."
    else msg="The remaining balance stays in default." end
    local savedTime=left and term(l.monthsLeft-left) or "—"
    local savedMoney=interest and money(interest) or "—"
    if m.page=="confirm" then
        dialog(m,u,"Confirm payment",msg,"Loan details")
        row(u,185,270,474,"Loan balance",money(l.amount))
        row(u,185,333,474,"Balance after payment",money(l.amount-P.pay))
        row(u,185,396,474,"Time saved",savedTime)
        row(u,719,270,474,"Available cash",money(d.cash))
        row(u,719,333,474,"Total payment today",money(P.pay))
        row(u,719,396,474,"Cash after payment",money(d.cash-P.pay),C.mint)
        row(u,185,480,1008,"Interest saved",savedMoney,C.mint)
        row(u,185,535,1008,"Collateral",#l.items==0 and "None" or full and "Released" or "Unchanged")
        action(m,"primary","Confirm payment",valid and function() go(m,"confirm") end or nil)
        return
    end
    summary(u,{{"Loan balance",money(l.amount),nil,288},{"Loan balance after payment",money(l.amount-P.pay),nil,385},
        {"Available cash",money(d.cash),nil,304},{"Cash after payment",money(d.cash-P.pay),valid and C.mint or C.red,363}})
    card(u,20,183,661,470,"Payment details")
    card(u,697,183,663,470,"Loan comparison")
    row(u,43,255,615,"Payment status",l.state~="active" and "In default" or l.past>0 and "Overdue" or "Current")
    V.amountField(m,u,41,308,616,"Payment amount",P.pay)
    row(u,43,394,615,"Full payoff amount",money(l.amount))
    row(u,43,468,615,"Early repayment fee",money(0))
    row(u,43,542,615,"Total payment today",money(P.pay))
    comparison(u,"Current loan","After payment")
    pair(u,305,"Payments remaining",l.paymentCount or "—",count or "—")
    pair(u,368,"Final payment date",l.monthsLeft and date(d,l.monthsLeft) or "—",
        left and (left==0 and "Today" or date(d,left)) or "—")
    pair(u,431,"Remaining interest",l.total and money(l.total-l.amount) or "—",nextInterest and money(nextInterest) or "—")
    row(u,719,504,617,"Time saved",savedTime)
    row(u,719,565,617,"Interest saved",savedMoney,C.mint)
    notice(m,valid and (full and "Full payment" or "Extra payment") or "Payment amount",msg,not valid)
    notice(m,"Early repayment","There is no fee for an extra payment or full payoff.")
    if #l.items>0 then notice(m,"Collateral","Full payment releases the collateral. A partial payment keeps it on the loan.") end
    if interest then notice(m,"Interest saved","This payment reduces future interest by "..savedMoney..".") end
    action(m,"primary","Review payment",valid and function()
        m.underlay=u.draws
        visit(m,"confirm","back")
    end or nil)
    action(m,"secondary",full and "Restore amount" or "Use payoff amount",function()
        if full then P.pay=m.prevPay or min(l.amount,d.cash,100000)
        else m.prevPay,P.pay=P.pay,l.amount end
        m.typed=nil
    end)
end

local function offer(m,u,d)
    local q=P.offer
    if q.replace then
        local old=P.loan
        local a,b={},{}
        for _,k in ipairs(old.items) do a[k]=true end
        for _,k in ipairs(q.items) do b[k]=true end
        local added,removed=0,0
        for k in pairs(a) do if not b[k] then removed=removed+1 end end
        for k in pairs(b) do if not a[k] then added=added+1 end end
        local same=q.step==old.step
        local diff=paymentChange(old,q.payment,q.step)
        local warning=q.excess and "The collateral value exceeds the loan by "..money(q.cap-q.amount).."." or nil
        if d.cash<q.fee then warning="Insufficient cash for the refinancing fee.  "..(warning or "") end
        dialog(m,u,"Confirm refinancing","Refinancing adds one agreement and keeps your payment history. Your score can decrease at month-end.",
            same and intervals[q.step].." payments" or "Payments",warning)
        row(u,185,270,474,"Current "..intervals[old.step]:lower().." payment",money(nextBill(old,d)))
        row(u,185,333,474,"New "..intervals[q.step]:lower().." payment",money(q.payment))
        row(u,185,396,474,(same and intervals[q.step] or "Monthly").." payment change",change(diff),costTone(diff))
        row(u,719,270,474,"Available cash",money(d.cash))
        row(u,719,333,474,"Refinancing fee",money(q.fee))
        row(u,719,396,474,"Cash after refinancing",money(d.cash-q.fee),d.cash<q.fee and C.red or C.mint)
        row(u,185,480,1008,"Net Loan Cost (includes fee)",change(q.netCost),costTone(q.netCost))
        row(u,185,535,1008,"Collateral",added.." Added, "..removed.." Removed")
    else
        summary(u,{{"Available cash",money(d.cash),nil,445},{"Loan amount",money(q.amount),C.mint,445},{"Cash after loan",money(d.cash+q.amount),C.mint,450}})
        for i,sign in ipairs({"+","="}) do
            local x=20+445*i
            u:box(x-19,82,39,72,C.tile)
            u:line(x-18,96,36,sign,30,C.muted,"center")
        end
        for i,label in ipairs({"Payment schedule","Loan costs","Collateral summary"}) do card(u,20+(i-1)*452,183,436,465,label) end
        u:box(41,243,395,96,C.inset)
        u:line(53,259,368,floor(q.term/q.step).." "..intervals[q.step]:lower().." payments",21,C.mint)
        u:line(53,296,368,"Over "..term(q.term),19,C.muted)
        row(u,41,370,395,"First payment",date(d,q.step))
        row(u,41,462,395,"Final payment",date(d,q.term))
        row(u,41,554,395,intervals[q.step].." payment",money(q.payment),C.mint)
        creditTerms(u,493,243,395,d,false)
        row(u,493,370,395,"Total interest",money(q.totalInterest))
        row(u,493,462,395,"Early repayment fee",money(0))
        row(u,493,554,395,"Total repayment",money(q.amount+q.totalInterest),C.mint)
        creditTerms(u,945,243,395,d,true)
        row(u,945,370,395,"Items selected",#q.items)
        row(u,945,462,395,"Total resale value",money(q.resale))
        row(u,945,554,395,"Collateral value",money(q.cap),C.mint)
        if q.excess then notice(m,"Excess collateral","The collateral value exceeds the loan by "..money(q.cap-q.amount)..".","warning") end
        notice(m,"Collateral","Equipment used as collateral cannot be sold or traded until it is released.")
        notice(m,"Default risk","If the loan enters default, the farm can lose the collateral.","warning")
    end
    local funded=not q.replace or d.cash>=q.fee
    action(m,"primary",q.replace and "Accept refinancing" or "Accept loan",funded and function() go(m,"accept") end or nil)
end
local function newEditor(m)
    local pay=m.page=="payment"
    local cap=pay and P.loan.amount or V.capacity()
    return LFSOAmount.new(pay and P.pay or P.amount,pay,cap,P.data.cash)
end
function V.amountField(m,u,x,y,w,label,value)
    u:surface(x,y,w,57,C.inset,C.border,m.page=="new" and "amount" or "pay")
    u:line(x+16,y+16,w*.56,label,19)
    u:line(x+w*.56,y+14,w*.44-15,m.typed and m.typed.digits=="" and "—" or money(value),22,C.mint,"right",true)
    u:field(m.page=="new" and "amount" or "pay",x,y,w,57,function()
        if m.gamepad then m.pad=newEditor(m) else m.typed=nil end
    end).framed=true
end
function V.typeDigit(m,n)
    if m.focus~="amount" and m.focus~="pay" then return false end
    local a=m.typed or newEditor(m)
    if n then a:enter(n) else a:erase() end
    if a.value>1000000000000 then a:erase() end
    m.typed=a
    if a.payment then P.pay=a.value else P.amount=a.value end
    return true
end
local function keypad(m,u)
    local a=m.pad
    u:beginModal(a.background,406,10,568,740)
    u:surface(406,10,568,740,C.bg,C.edge)
    u:box(408,19,564,61,C.header)
    u:box(408,80,564,1,C.border)
    u:line(437,29,300,a.payment and "Payment amount" or "Loan amount",25,C.white,nil,true)
    u:line(738,35,203,"Whole units",17,C.muted,"right")
    u:surface(433,99,514,73,C.footer,C.edge)
    u:line(451,113,477,a.digits=="" and "—" or money(a.value),35,C.white,"right",true)
    local missing=not a.payment and a.maximum==0
    local ink=missing and C.amber or a.value>a.maximum and C.red or C.mint
    u:line(437,189,276,a.payment and "Full payoff amount" or "Max Available Loan",19,ink)
    u:line(716,187,228,missing and "—" or (a.payment and money(a.maximum) or P.loanLimit(a.maximum)),21,ink,"right",true)
    if a.payment and a.value>a.cash then u:line(438,218,490,"Insufficient cash",16,C.red)
    elseif a.payment and nearPayoff(a.value,a.maximum) then
        u:line(438,218,490,"For full payment, cancel and select “Use payoff amount”.",16,C.amber)
    end
    for i=0,9 do
        local ix=i==0 and 10 or i-1
        local x,y=434+174*(ix%3),246+77*floor(ix/3)
        u:button("key"..i,x,y,164,66,tostring(i),function() a.key=i a:enter(i) end,a.key==i)
    end
    u:box(408,566,564,174,C.footer)
    u:box(408,566,564,1,C.border)
    for i,key in ipairs({"D","A","X"}) do
        local x=422+(i-1)*182
        u:surface(x,589,172,55,C.key,C.edge)
        u:line(x+7,606,158,({"Move","Enter digit","Backspace"})[i],17,C.white,"center",true,key)
    end
    u:button("acceptPad",476,663,205,55,"Accept",a:valid() and function() V.acceptAmount(m) end or nil,true,"Y")
    u:button("cancelPad",699,663,205,55,"Cancel",function() m.pad=nil end,false,"B")
end
function V.acceptAmount(m)
    local a=m.pad
    if not a or not a:valid() then return end
    if a.payment then P.pay=a.value else P.amount=a.value end
    m.pad,m.typed=nil,nil
end
function V.back(m)
    if m.pad then m.pad=nil return end
    local page=m.page
    if page=="home" then return end
    if page=="collateral" then
        P.order,P.checked=m.priorOrder,m.priorChecked
        P:build()
        open(m,"new","collateral")
    elseif page=="equipment" then
        m.equipment=nil
        open(m,"home","equipmentLink")
    elseif page=="offer" then P:send("edit")
    elseif page=="confirm" then
        if P.loan.state=="settling" then visit(m,"recovery","asset1")
        else P.screen="detail" m.lastScreen="detail" P:build() open(m,"payment","pay") end
    elseif page=="payment" or page=="order" or page=="recovery" or (page=="new" and P.loan) then
        visit(m,"detail","primary")
    elseif page=="detail" or (page=="new" and m.fromLoans) then
        local index=min(#P.data.loans,page=="new" and m.fromLoans or m.loanIndex or 1)
        P.screen,m.lastScreen="home","home"
        tab(m,"loans")
        m.loanIndex,m.focus=index,index>0 and "loan"..index or "tab2"
    else tab(m,"home") end
end
function V.page(m,step)
    local page=m.page
    if page=="collateral" or page=="order" then
        local f=m.ui.byId[m.focus]
        if f and f.asset then
            local i=f.asset
            local j=i+step
            if P.order[j] then
                P.order[i],P.order[j]=P.order[j],P.order[i]
                m.asset=j
                focus(m,"asset"..j)
                P:build()
            end
        end
    elseif page=="home" or page=="loans" or page=="credit" then
        local index=page=="home" and 1 or page=="loans" and 2 or 3
        local key=({"home","loans","credit"})[index+step]
        if key then tab(m,key) end
    else return false end
    return true
end
local pages={home=overview,loans=loans,credit=report,new=funding,detail=detail,
    payment=payment,confirm=payment,offer=offer,collateral=assets,equipment=assets,order=assets,recovery=assets}
function V.build(m)
    local d=P.data
    m.messages,m.primary,m.secondary,m.modal={},nil,nil,false
    m.primaryText,m.secondaryText,m.selectLabel=nil,nil,nil
    local u=LFSOControls.new()
    m.ui=u
    u:box(0,0,1380,760,C.bg)
    if not d or P.waiting then
        m.pad,m.typed,m.drag,m.pressed=nil,nil,nil,nil
        if not d then
            m.priorChecked,m.priorOrder,m.lastData,m.lastScreen=nil,nil,nil,nil
            m.focus,m.page,m.underlay,m.equipment,m.fromLoans,m.prevPay=nil,nil,nil,nil,nil,nil
        end
        u:line(42,64,1250,P.waiting and "Waiting for server" or P.note or "Finance unavailable",24)
        return
    end
    if m.lastData~=d or m.lastScreen~=P.screen then
        m.lastData,m.lastScreen=d,P.screen
        local target=({home="loansLink",new=P.loan and "term" or "amount",detail="primary",offer="back",
            confirm="back",credit="factor1",order="asset1",recovery="asset1"})[P.screen]
        open(m,P.screen,target)
        m.asset,m.factor,m.history=1,1,1
        if P.screen~="confirm" then m.prevPay=nil end
    end
    if m.pad and m.pad.snapshot==d then
        keypad(m,u)
        return
    end
    header(m,u)
    pages[m.page](m,u,d)
    if (d.changed or d.reviewAgain) and d.message and d.message~="" and (m.page=="new" or m.page=="payment") then
        table.insert(m.messages,1,{"Review required",d.message,true})
    end
    if m.modal then confirmActions(m,u) return end
    m.underlay=nil
    if #m.messages==0 then notice(m,"Farm finance","Review the values before you confirm.") end
    m.msg=min(m.msg or 1,#m.messages)
    local message=m.messages[m.msg]
    local warning=message[3]=="warning"
    local ink=warning and C.amber or message[3] and C.red or C.blue
    u:surface(20,657,1340,60,warning and C.caution or message[3] and C.alert or C.info,C.edge)
    u:box(20,661,4,52,ink)
    u:icon(message[3] and "warning" or "info",38,675,24,ink)
    u:line(74,675,206,message[1],18,ink,nil,true)
    u:box(289,669,1,37,C.edge)
    local text=message[2]
    local first,second
    if #text>84 then first,second=text:match("^(.+)%s+(.+)$",1) end
    if first then
        local split=text:sub(1,75):match("^.*()%s")
        if split then first,second=text:sub(1,split-1),text:sub(split+1) end
        u:line(311,666,852,first,18)
        u:line(311,690,852,second,18)
    else u:line(311,675,852,text,18) end
    if #m.messages>1 then
        u:surface(1181,666,159,43,C.inset,C.edge,"message")
        u:icon("left",1194,678,18,C.mint)
        u:line(1216,676,90,m.msg.." / "..#m.messages,18,C.white,"center",true)
        u:icon("right",1309,678,18,C.mint)
        u:field("message",1181,666,159,43,nil,function(step) m.msg=(m.msg-1+step)%#m.messages+1 end).framed=true
    end
    u:box(0,721,1380,39,C.footer)
    if m.pad then
        m.pad.snapshot,m.pad.background=d,u.draws
        keypad(m,u)
        return
    end
    if not u.byId[m.focus] then m.focus=u.fields[1] and u.fields[1].id or nil end
    local f=u.byId[m.focus]
    if not f then return end
    local x=26
    local function hint(key,keyName,label,width)
        if m.gamepad then
            local size=(key=="A") and 24 or 32
            if key=="both" then
                u:icon("LT",x,721,38)
                u:icon("RT",x+42,721,38)
                size=80
            elseif key=="LT" or key=="RT" then
                size=38
                u:icon(key,x,721,size)
            else
                u:icon(key,x,740-size/2,size)
            end
            u:line(x+size+9,730,width-size-18,label,17,C.white,nil,true)
        else
            u:line(x,730,width-14,keyName.."    "..label,17,C.muted,nil,true)
        end
        x=x+width
    end
    hint("L","Tab","Move focus",181)
    if f.adjust then hint("horizontal","← / →",m.focus=="message" and "Change message" or "Change value",229)
    elseif f.scroll then hint("vertical","↑ / ↓",f.asset and m.page=="collateral" and "Choose item" or "Scroll list",188) end
    if (m.page=="collateral" or m.page=="order") and f.asset then
        hint("LT","Q","Move up",155)
        hint("RT","E","Move down",170)
    elseif m.page=="home" or m.page=="loans" or m.page=="credit" then
        hint("both","Q / E","Change tab",235)
    end
    if f.run and m.page~="recovery" and m.page~="order" and m.page~="equipment" then
        local label=m.focus=="amount" or m.focus=="pay"
        if label and not m.gamepad then
            u:line(x,730,260,"0–9    Enter amount",17,C.muted)
        elseif f.asset then
            m.selectLabel=P.checked[P.order[f.asset]] and "Deselect item" or "Select item"
        elseif m.page~="credit" then hint("A","Enter",label and "Enter amount" or "Open",218) end
    end
end
