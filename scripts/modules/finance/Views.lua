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
local function change(n) return (n>0 and "+" or "")..money(n) end
local function tone(n) return n>0 and C.amber or n<0 and C.mint or C.white end
local function term(n) return n==1 and "1 month" or n.." months" end
local function due(l,d)
    if l.state~="active" then return "In default" end
    if l.past>0 then return "Overdue" end
    return "In "..term(l.due-d.month)
end
local function color(score)
    if score<580 then return C.red end
    if score<670 then return C.amber end
    if score<740 then return C.lime end
    if score<800 then return C.mint end
    return C.blue
end
local function gauge(u,x,y,score)
    u:line(x,y,230,"Credit score",19,C.white,"center")
    u.draws[#u.draws+1]={gauge=true,x=x+9,y=y+28,w=212,h=106}
    local angle=(score-300)*math.pi/550
    local sx,sy=x+115-97*math.cos(angle),y+134-97*math.sin(angle)
    u:box(sx-6,sy-6,12,12,C.bg)
    u:box(sx-4,sy-4,8,8,C.white)
    u:line(x+25,y+71,180,score.." / 850",26,C.white,"center")
    u:line(x+22,y+105,186,F.rating(score).name,19,color(score),"center")
    u:line(x+4,y+137,50,"300",15,C.muted)
    u:line(x+174,y+137,50,"850",15,C.muted,"right")
end
local function row(u,x,y,w,label,value,ink)
    u:line(x,y,w*.55,label,19,C.muted)
    u:line(x+w*.55,y,w*.45,value,20,ink,"right")
    u:box(x,y+34,w,1,C.edge)
end
local function card(u,x,y,w,h,label)
    u:box(x,y,w,h,C.tile)
    u:line(x+21,y+16,w-42,label,23)
end
local function summary(u,cells)
    u:box(20,70,1340,96,C.tile)
    local x=20
    for i,v in ipairs(cells) do
        local w=v[4] or 335
        if i>1 then u:box(x,86,1,64,C.edge) end
        u:line(x+22,83,w-44,v[1],18,C.muted)
        u:line(x+22,113,v[5] or w-44,v[2],27,v[3])
        x=x+w
    end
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
    for i,r in ipairs(P.rows) do
        if r.op==op and (ref==nil or r.ref==ref) then
            P.index=i
            P:navigate(InputAction.LFSO_SELECT)
            return
        end
    end
end
local function selectLoan(m,l)
    if l.state=="active" and l.past==0 and not l.total then
        l.monthsLeft,l.total,l.paymentCount=F.remaining(l,P.data.month)
    end
    P.loan,P.pay,P.inc=l,min(100000,l.amount),3
    visit(m,"detail","payment")
end
local function loanForm(m,l)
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
    u:line(22,16,tabs and 380 or 570,tabs and "LFSO  /  Farm finance" or (captions[page] or "Farm finance")..(P.loan and "   /   "..title(P.loan) or ""),27)
    if tabs then
        for i,key in ipairs({"home","loans","credit"}) do
            local x=710+(i-1)*216
            u:line(x,19,205,({"Overview","Loans","Credit report"})[i],21,key==page and C.mint or C.muted,"center")
            if key==page then u:box(x+21,54,163,3,C.mint) end
            u:field("tab"..i,x,5,205,54,function() tab(m,key) end)
        end
    else
        if page~="detail" and page~="payment" and page~="offer" then
            u:line(900,18,451,"Available cash    "..money(P.data.cash),21,C.muted,"right")
        end
    end
end
local function overview(m,u,d)
    local scheduled,past,available,first,eligible=0,0,0,nil,nil
    for _,l in ipairs(d.loans) do
        if l.state=="active" then
            past=past+l.past
            if l.due==d.month+1 and l.due<=l.maturity then
                local charge=floor((l.accrual+l.principal*l.rate)/1200+.5)
                local amount=l.principal-l.past+l.billed+charge
                scheduled=scheduled+(l.due==l.maturity and amount or min(max(l.payment,charge),amount))
            end
            if l.remaining and F.durations[l.kind][1]<=l.remaining+24 then eligible=eligible or l end
        elseif not first or first.state~="settling" then first=l end
    end
    for _,item in ipairs(d.items) do if item.lock==0 then available=available+item.value end end
    local rating=F.rating(d.score)
    local top=70
    if not first then
        u:box(20,70,1340,54,past>0 and C.alert or C.green)
        u:line(41,85,1200,past>0 and "Overdue     "..money(past) or "All payments current",21,past>0 and C.red or C.mint)
        top=139
    end
    local payoff=0
    for _,l in ipairs(d.loans) do
        if l.state=="settling" then payoff=payoff+l.amount end
    end
    local balance=d.cash-scheduled-past-payoff
    u:box(20,top,1340,191,C.tile)
    u:line(45,top+43,310,"Cash after payments",22)
    u:line(45,top+76,310,money(balance),40,balance<0 and C.red or C.mint)
    if first and first.state=="settling" then u:line(45,top+134,300,"Includes full payoff",17,C.muted) end
    for _,x in ipairs({376,700,978}) do u:box(x,top+24,1,143,C.edge) end
    u:line(401,top+25,268,"Available cash",19,C.muted)
    u:line(401,top+51,268,money(d.cash),25)
    u:line(401,top+102,268,"Total loan balance",19,C.muted)
    u:line(401,top+128,268,d.overview.balance,25)
    gauge(u,725,top+15,d.score)
    u:field("report",710,top+6,255,179,function() credit(m) end)
    u:line(1004,top+26,323,"Credit terms",23)
    row(u,1004,top+77,330,"Annual interest rate",rating.rate.."%")
    row(u,1004,top+129,330,"Collateral limit",rating.limit.."%")
    local start=top+207
    card(u,20,start,661,321,"Payment summary")
    card(u,697,start,663,321,"Borrowing capacity")
    row(u,42,start+65,616,"Scheduled this month",money(scheduled))
    row(u,42,start+115,616,"Overdue",money(past),past>0 and C.red or C.white)
    if first then
        row(u,42,start+165,616,first.state=="settling" and "Full payoff for pending sales" or "Unpaid default balance",money(payoff>0 and payoff or first.amount),C.red)
    else row(u,42,start+165,616,"Due this month",money(past+scheduled),C.mint) end
    row(u,719,start+65,619,"Available equipment",money(available))
    row(u,719,start+115,619,"Collateral limit",rating.limit.."% of resale value")
    row(u,719,start+165,619,"Max Available Loan",first and "Unavailable" or money(F.capacity(d.score,available)),first and C.red or C.mint)
    u:button("loansLink",42,start+237,282,54,"View loans",function() tab(m,"loans") end)
    u:button("creditLink",719,start+237,282,54,"Credit report",function() credit(m) end)
    if first then
        for _,l in ipairs(d.loans) do
            if l.state=="settling" then
                local text=l.deadline>d.month and "Pay "..money(l.amount).." on "..title(l).." before the end of this month to stop repossession."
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
    notice(m,"Credit score","Your credit rating sets the interest rate and collateral limit for new loans.")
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
    summary(u,{{"Loans",n},{"Total loan balance",d.overview.balance},{"Overdue",d.overview.overdue},{"Available cash",money(d.cash),C.mint}})
    u:box(20,183,1340,460,C.tile)
    local xs={42,320,545,773,943,1157,1332}
    for j,text in ipairs({"Loan","Frequency","Next due","Annual rate","Payment","Balance"}) do
        u:line(xs[j],207,xs[j+1]-xs[j]-16,text,18,C.muted)
    end
    if n==0 then u:line(43,284,870,"No outstanding loans",22) end
    m.loanIndex=min(n,m.loanIndex or 1)
    scrollTo(m,m.loanIndex,n,5)
    for i=m.offset,min(n,m.offset+4) do
        local l=d.loans[i]
        local y=245+(i-m.offset)*76
        local ink=(l.state~="active" or l.past>0) and C.red or C.white
        u:box(35,y,1297,1,C.edge)
        for j,text in ipairs({title(l),intervals[l.step],due(l,d),l.rate.."%",l.state=="active" and money(l.payment) or "—",money(l.amount)}) do
            u:line(xs[j],y+23,xs[j+1]-xs[j]-16,text,20,j==3 and ink or C.white)
        end
        local field=u:field("loan"..i,35,y,1297,73,function() m.loanIndex=i selectLoan(m,l) end,nil,function(step)
            m.loanIndex=max(1,min(n,i+step))
            focus(m,"loan"..m.loanIndex)
        end)
        field.group,field.current="loans","loan"..m.loanIndex
    end
    track(u,1341,245,375,m.offset,n,5,function(i)
        m.loanIndex,m.focus=i,"loan"..i
    end)
    notice(m,"Loan details","Select a loan to view its payments, collateral and refinancing options.")
    if not d.blocked then action(m,"primary","New cash loan",function() loanForm(m) end) end
end
local factors={"Payment history","Debt-to-asset ratio","Credit history length","Credit mix","Recent agreements"}
local weights={40,30,15,5,10}
local function report(m,u,d)
    local r=d.credit
    local s=r.snapshot
    local band=F.rating(d.score)
    local nextBand=F.nextRating(d.score)
    u:box(20,70,1340,180,C.tile)
    gauge(u,52,82,d.score)
    u:line(330,100,390,"Current credit terms",23)
    row(u,330,150,410,"Annual interest rate",band.rate.."%")
    row(u,330,196,410,"Collateral limit",band.limit.."%")
    u:line(819,100,486,"Next rating",23)
    if nextBand then
        row(u,819,150,500,nextBand.name,nextBand.min.." points",color(nextBand.min))
        row(u,819,196,500,"Points needed",nextBand.min-d.score)
    else u:line(819,157,460,"Highest rating reached",22,C.mint) end
    if not s then notice(m,"Credit report","The first breakdown will be available at month-end.") return end
    if not r.points then r.points=F.points(s) end
    local k=m.factor or 1
    card(u,20,265,508,390,"Credit factors")
    for i,name in ipairs(factors) do
        local y=321+(i-1)*57
        u:box(34,y,480,55,k==i and C.green or C.tile)
        u:line(47,y+15,265,name,19)
        u:line(318,y+15,64,weights[i].."%",19,C.muted,"right")
        u:line(391,y+15,109,points(r.points[i]),20,C.mint,"right")
        u:field("factor"..i,34,y,480,55,function() m.factor=i end)
    end
    u:line(46,617,404,"Base score     300",18,C.muted)
    card(u,544,265,816,390,factors[k])
    local x,w=568,768
    if k==1 then
        u:line(1050,284,280,"Finance year "..r.year,19,C.muted,"right")
        local n=#r.rows+2
        local function historyRow(y,month,id,label,value,ink)
            u:line(x,y,103,month,17,C.muted)
            u:line(x+115,y,92,id,17)
            u:line(x+223,y,348,label,18)
            u:line(x+576,y,165,value,18,ink,"right")
        end
        historyRow(321,"Month","Loan","Event","Points",C.muted)
        m.history=max(1,min(m.history or 1,max(1,n-6)))
        for i=m.history,min(n,m.history+6) do
            local y=354+(i-m.history)*34
            if i==1 then historyRow(y,"","","Carryover",points(r.carry*2.2))
            elseif i==n then
                local delta=s.history-r.carry
                historyRow(y,"","","Net change this year",signed(delta*2.2),tone(-delta))
            else
                local e=r.rows[i-1]
                historyRow(y,e.month,e.loan and "#"..e.loan or "",e.event,signed(e.change*2.2),tone(-e.change))
            end
        end
        track(u,1327,352,231,m.history,n,7,function(i)
            m.history,m.focus=i,"history"
        end)
        u:field("history",556,313,790,280,nil,nil,function(step) m.history=m.history+step end)
        notice(m,"Payment history","Net change this year   "..signed((s.history-r.carry)*2.2).." points. Select the history to scroll.")
    elseif k==2 then
        row(u,x,337,w,"Total debt",money(s.debt))
        row(u,x,394,w,"Total assets",money(s.assets))
        row(u,x,451,w,"Debt-to-asset ratio",s.assets>0 and points(s.debt/s.assets) or "—")
        notice(m,"Debt and assets","A lower debt-to-asset ratio can increase your credit score.")
    elseif k==3 then
        u:line(922,284,409,floor(s.age/12).." years   "..(s.age%12).." months",19,C.muted,"right")
        u:line(568,338,300,"Points accrued",20)
        u:box(603,413,691,8,C.edge)
        u:box(603,413,691*s.age/120,8,C.mint)
        for i=0,10 do u:box(603+69*i,408,2,18,C.white) end
        u:line(545+690*s.age/120,374,115,points(r.points[k]),21,C.mint,"center")
        for i,v in ipairs({"0.00","41.25","82.50"}) do u:line(548+(i-1)*345,436,110,v,18,C.muted,"center") end
        row(u,x,460,w,"Points per year",points(8.25))
        row(u,x,501,w,"Time to maximum",term(120-s.age))
        row(u,x,541,w,"Points available",points(82.5-r.points[k]))
        notice(m,"Credit history","Each year adds 8.25 points until you reach 10 years.")
    elseif k==4 then
        local count=0
        u:line(x,318,245,"Loan type",17,C.muted)
        u:line(x+263,318,264,"Credit",17,C.muted)
        u:line(x+550,318,218,"Points earned",17,C.muted,"right")
        for i,kind in ipairs(kinds) do
            local y=352+(i-1)*45
            local used=s.mix[kind]
            if used then count=count+1 end
            u:line(x,y,254,names[kind],19)
            u:line(x+263,y,264,used and "[X]   Earned" or "[  ]   Not earned",19,used and C.mint or C.muted)
            u:line(x+550,y,218,points(used and 6.875 or 0),19,C.white,"right")
        end
        row(u,x,545,w,"Loan types used",count.." / 4")
        notice(m,"Credit mix","You earn points once per loan type. You keep the points after you pay off the loan.")
    else
        u:line(939,284,394,"Last 12 months     "..(s.recent>=16 and "16+" or s.recent),19,C.muted,"right")
        for i=1,16 do
            local left=x+(i>8 and 395 or 0)
            local y=351+((i-1)%8)*30
            if i==1 or i==9 then
                u:line(left,317,182,"Agreements",17,C.muted)
                u:line(left+193,317,176,"Points lost",17,C.muted,"right")
            end
            local here=i==max(s.recent,1)
            if here then u:box(left-4,y-4,380,29,C.green) end
            u:line(left,y,67,i==1 and "0–1" or i==16 and "16+" or i,17)
            if here then u:line(left+76,y,154,"Your farm",17,C.mint) end
            u:line(left+208,y,160,points(.55*F.recentLoss(i)),17,C.white,"right")
        end
        notice(m,"Recent agreements","The first agreement costs no points. Refinancing counts as a new agreement.")
    end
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
    u:line(1148,y,183,after,19,C.white,"right")
    u:box(720,y+30,611,1,C.edge)
end
local function paymentChange(old,amount,step)
    if step==old.step then return amount-old.payment end
    return floor(amount/step-old.payment/old.step+.5)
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
    local ok=amount>=100 and amount<=cap and (not old or fee<=d.cash)
    if old then
        local net=amount+interest+fee-old.total
        local diff=paymentChange(old,payment,step)
        local interval=old.step==step and intervals[step] or "Monthly"
        summary(u,{{"Current "..intervals[old.step]:lower().." payment",money(old.payment),nil,293},
            {"New "..intervals[step]:lower().." payment",money(payment),nil,429,196},
            {"Net Loan Cost",change(net),tone(net),258},{"Cash after refinancing",money(d.cash-fee),nil,360}})
        u:line(550,121,169,change(diff).."  "..interval:lower(),17,tone(diff),"right")
    else
        summary(u,{{"Loan amount",money(amount)},{intervals[step].." payment",money(payment)},
            {"Total repayment",money(amount+interest)},{"Cash after loan",money(d.cash+amount),C.mint}})
    end
    card(u,20,183,660,470,"Loan settings")
    card(u,697,183,663,470,old and "Refinancing terms" or "Loan terms")
    local function selector(id,label,value,y,op)
        local function adjust(delta)
            for i,r in ipairs(P.rows) do
                if r.op==op then
                    P.index=i
                    P:navigate(delta<0 and InputAction.LFSO_LEFT or InputAction.LFSO_RIGHT)
                    return
                end
            end
        end
        u:box(40,y,618,57,C.inset)
        u:line(56,y+16,304,label,19)
        u:line(382,y+16,30,"<",20,C.mint,"center")
        u:line(412,y+16,193,value,20,C.mint,"center")
        u:line(605,y+16,30,">",20,C.mint,"center")
        u:field(id,40,y,618,57,nil,adjust).split=509
    end
    row(u,42,248,614,"Credit score",d.score.." / 850   "..rating.name,color(d.score))
    if old then row(u,42,311,614,"Loan balance",money(amount))
    else V.amountField(m,u,40,299,618,"Loan amount",amount) end
    selector("term","Loan term",months==12 and "1 year" or floor(months/12).." years",369,"term")
    selector("frequency","Payment frequency",intervals[step],439,"step")
    local function selectItems()
        m.priorOrder,m.priorChecked={},{}
        for i,v in ipairs(P.order) do m.priorOrder[i]=v end
        for k,v in pairs(P.checked) do m.priorChecked[k]=v end
        m.asset=1
        open(m,"collateral","asset1")
    end
    u:button("collateral",40,528,618,64,"Select collateral     /     "..#P.selected.." selected",selectItems)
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
        row(u,720,248,617,"Annual interest rate",rating.rate.."%")
        row(u,720,303,617,"Total interest",money(interest))
        row(u,720,358,617,"First payment","In "..term(step))
        row(u,720,413,617,"Payments",floor(months/step))
        row(u,720,468,617,"Early repayment fee",money(0))
    end
    local ink=#P.selected==0 and C.amber or cap<amount and C.red or C.mint
    local x,y=old and 42 or 720,old and 605 or 553
    u:line(x,y,347,old and "Collateral value" or "Max Available Loan",22,ink)
    u:line(x+351,y-3,264,#P.selected==0 and "—" or money(cap),25,ink,"right")
    if #P.selected==0 then notice(m,"Collateral required","Select equipment before you review the loan.",true)
    elseif cap<amount then notice(m,"Insufficient collateral","Select more equipment or reduce the loan amount.",true)
    elseif old and fee>d.cash then notice(m,"Insufficient cash","The farm must pay the refinancing fee in full.",true) end
    notice(m,"Credit score","Your rating sets the "..rating.rate.."% annual rate and the "..rating.limit.."% collateral limit.")
    if old then
        notice(m,"Net Loan Cost","New payments plus the fee, less the remaining payments on the current loan.")
        if step~=old.step then
            notice(m,"Payment change","Monthly amounts for comparison    Current "..money(floor(old.payment/old.step+.5)).."    New "..money(floor(payment/step+.5)))
        end
    end
    action(m,"primary",old and "Review refinancing" or "Review loan",ok and function()
        if old then m.underlay=u.draws end
        go(m,"quote")
    end or nil)
    action(m,"secondary","Select collateral",selectItems)
end
function V.capacity()
    local sum=0
    for _,i in ipairs(P.selected) do sum=sum+P.data.items[i].value end
    return F.capacity(P.data.score,sum),sum
end

local function assets(m,u,d)
    local l=P.loan
    local recovery=m.page=="recovery"
    local order=m.page=="order"
    local count=recovery and #l.items or #P.order
    local current=min(count,m.asset or 1)
    local limit=6
    scrollTo(m,current,count,limit)
    card(u,20,70,799,583,"Collateral")
    u:line(554,88,240,count==0 and "0 items" or m.offset.."–"..min(count,m.offset+limit-1).." of "..count,18,C.muted,"right")
    u:line(44,142,124,"Sale order",17,C.muted)
    u:line(209,142,380,"Equipment",17,C.muted)
    u:line(601,142,175,"Resale value",17,C.muted,"right")
    local ranked,proceeds,marked=0,0,0
    for i=1,count do
        local idx=not recovery and P.order[i] or nil
        local key
        if order then key=l.items[idx] elseif recovery then key=l.items[i] else key=d.items[idx].key end
        local value=P.prices[key]
        local selected=order or recovery or P.checked[idx]
        local risk=recovery and proceeds<l.amount
        if risk then proceeds,marked=proceeds+(value or 0),marked+1 end
        if selected then ranked=ranked+1 end
        if i>=m.offset and i<m.offset+limit then
            local y=178+(i-m.offset)*64
            local colorName=risk and C.red or selected and C.mint or C.muted
            u:box(35,y,753,62,selected and C.green or C.inset)
            if risk then u:box(35,y,5,62,C.red) end
            u:line(55,y+19,78,selected and ranked or "",20,colorName,"center")
            if risk then
                u:box(162,y+29,19,15,C.red)
                u:box(165,y+19,13,11,C.red)
                u:box(168,y+22,7,7,C.green)
            elseif not order and not recovery then
                u:line(148,y+18,44,selected and "[X]" or "[  ]",20,colorName,"center")
            end
            if selected and not m.gamepad and not recovery then u:line(110,y+18,35,"=",22,C.muted) end
            u:line(209,y+19,381,P.names[key] or "Unavailable",19)
            u:line(595,y+19,180,value and money(value) or "—",19,C.white,"right")
            local function choose()
                m.asset=i
                if not recovery and not order then go(m,"item",idx) end
            end
            local f=u:field("asset"..i,35,y,753,62,choose,nil,function(step)
                m.asset=min(count,max(1,i+step))
                focus(m,"asset"..m.asset)
            end)
            f.group,f.current="assets","asset"..current
            f.asset=i
            f.drag=selected and not recovery
        end
    end
    track(u,796,178,381,m.offset,count,limit,function(i)
        m.asset,m.focus=i,"asset"..i
    end)
    if count==0 then u:line(49,228,680,"No eligible equipment",21,C.muted) end
    if recovery then
        u:box(45,605,19,15,C.red)
        u:box(48,595,13,11,C.red)
        u:box(51,598,7,7,C.tile)
        u:line(76,598,710,"Marked for repossession     "..marked.." of "..count,20,C.red)
        card(u,835,70,525,273,"Repossession summary")
        row(u,857,145,479,"Repossession",l.deadline>d.month and "End of this month" or "Recovery incomplete",C.red)
        row(u,857,206,479,"Estimated sale proceeds",money(proceeds))
        row(u,857,267,479,"Estimated cash returned",money(max(0,proceeds-l.amount)),C.mint)
        card(u,835,359,525,294,"Pay in full to cancel repossession")
        row(u,857,432,479,"Available cash",money(d.cash))
        row(u,857,494,479,"Full payoff amount",money(l.amount))
        row(u,857,556,479,"Cash after payoff",money(d.cash-l.amount),d.cash<l.amount and C.red or C.mint)
        notice(m,"Risk of cargo loss","Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses.",true)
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
        row(u,857,150,479,"Loan amount",money(P.amount))
        row(u,857,222,479,"Items selected",#P.selected)
        row(u,857,294,479,"Combined resale value",money(resale))
        row(u,857,366,479,"Collateral limit",F.rating(d.score).limit.."%")
        local ink=#P.selected==0 and C.amber or cap<P.amount and C.red or C.mint
        u:line(857,465,300,P.loan and "Collateral value" or "Max Available Loan",21,ink)
        u:line(1158,465,178,#P.selected==0 and "—" or money(cap),21,ink,"right")
        if #P.selected==0 then notice(m,"Collateral required","Select equipment before you review the loan.",true) end
        notice(m,"Credit score","Your rating sets the collateral limit at "..F.rating(d.score).limit.."% of the selected resale value.")
        action(m,"primary","Use selection",function() open(m,"new","collateral") end)
    end
    if not recovery then
        local buttons=m.gamepad and "LB / RB" or "Q / E"
        u:line(46,597,732,buttons.."     Move up / down",18,C.muted)
        notice(m,"Sale order","The first selected item sells first. Only a manual move changes the order.")
    end
end

local function detail(m,u,d)
    local l=P.loan
    local active=l.state=="active"
    local recovery=l.state=="settling"
    summary(u,{{"Loan balance",money(l.amount)},{intervals[l.step].." payment",active and money(l.payment) or "—"},
        {"Next due",due(l,d),active and l.past==0 and C.white or C.red},{"Available cash",money(d.cash),C.mint}})
    card(u,20,183,661,470,recovery and "Repossession" or "Refinancing")
    card(u,697,183,663,470,"Current loan")
    local function payment()
        m.prevPay=nil
        P.pay=min(100000,l.amount,max(0,d.cash))
        open(m,"payment","pay")
    end
    if recovery then
        row(u,43,260,615,"Repossession",l.deadline>d.month and "End of this month" or "Recovery incomplete",C.red)
        row(u,43,332,615,"Full payoff amount",money(l.amount))
        action(m,"primary","View repossession",function() m.asset=1 visit(m,"recovery","asset1") end)
        notice(m,"Loan in default","Pay the full balance to stop repossession.",true)
    else
        local can=l.remaining and F.durations[l.kind][1]<=l.remaining+24 and not d.blocked
        row(u,43,259,615,"Status",can and "Available" or "Unavailable",can and C.mint or C.amber)
        row(u,43,317,615,"Credit score",d.score.." / 850   "..F.rating(d.score).name,color(d.score))
        row(u,43,375,615,"New annual interest rate",can and F.rating(d.score).rate.."%" or "—")
        row(u,43,433,615,"Refinancing fee",can and money(100000+floor(l.amount/50+.5)) or "—")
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
            u:box(500,265,19,15,C.amber)
            u:box(503,255,13,11,C.amber)
            u:box(506,258,7,7,C.tile)
        else
            local terms={}
            for _,months in ipairs(F.durations[l.kind]) do
                if months<=l.remaining+24 then terms[#terms+1]=tostring(months) end
            end
            notice(m,"Loan terms",table.concat(terms,", ").." months. Monthly or quarterly payments. Annual payments start at 24 months.")
            notice(m,"Refinancing fee","Pay "..money(100000).." plus 2% of the loan balance in cash when you accept.")
        end
        action(m,"secondary","Make a payment",payment)
    end
    if active and #l.items>1 then
        u:button("order",43,526,390,58,"Change sale order",function()
            m.asset=1
            go(m,"order")
        end)
    end
    row(u,719,241,617,"Payment status",l.state~="active" and "In default" or l.past>0 and "Overdue" or "Current")
    row(u,719,286,617,"Time to payoff",l.monthsLeft and term(l.monthsLeft) or "—")
    row(u,719,331,617,"Payments remaining",l.paymentCount or "—")
    row(u,719,376,617,"Final payment",l.monthsLeft and "Month "..(d.month+l.monthsLeft) or "—")
    row(u,719,421,617,"Collateral",#l.items==1 and "1 item" or #l.items.." items")
    row(u,719,466,617,"Annual interest rate",l.rate.."%")
    row(u,719,511,617,"Early repayment fee",money(0))
    row(u,719,556,617,"Remaining interest",l.total and money(l.total-l.amount) or "—")
    row(u,719,601,617,"Total remaining repayment",l.total and money(l.total) or "—")
    if l.total then notice(m,"Total repayment","The remaining payments include the loan balance and future interest.") end
end

local function dialog(m,u,label,message)
    u.draws,u.fields,u.byId={},{},{}
    for _,r in ipairs(m.underlay or {}) do u.draws[#u.draws+1]=r end
    u:box(0,0,1380,760,C.black)
    u:box(146,73,1088,593,C.bg)
    u:box(146,73,1088,61,C.tile)
    u:line(171,88,990,label.."   /   "..title(P.loan),25)
    u:box(166,148,1048,58,C.info)
    u:line(183,166,1016,message,19,C.blue)
    u:box(166,222,514,236,C.tile)
    u:box(700,222,514,236,C.tile)
    u:button("back",1036,592,178,54,"Back",function() V.back(m) end)
    m.focus="back"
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
    if not valid then msg="Check the available cash, payment amount and full payoff amount."
    elseif full then msg=l.state=="settling" and "Payment cancels repossession. The default stays on your record." or
        (#l.items>0 and "Full payment closes the loan and releases all collateral." or "Full payment closes the loan.")
    elseif l.past>0 then msg="Payments clear the oldest unpaid installment first."
    elseif l.state=="active" then
        local capital=l.principal-P.pay
        local charge=floor((l.accrual+(l.due-d.month)*capital*l.rate)/1200+.5)
        local nextAmount=l.due==l.maturity and capital+charge or min(capital+charge,max(l.payment,charge))
        msg="The next payment of "..money(nextAmount).." is due in "..term(l.due-d.month).."."
    else msg="The remaining balance stays in default." end
    local savedTime=left and term(l.monthsLeft-left) or "—"
    local savedMoney=interest and money(interest) or "—"
    if m.page=="confirm" then
        dialog(m,u,"Confirm payment",msg)
        row(u,185,254,474,"Loan balance",money(l.amount))
        row(u,185,325,474,"Balance after payment",money(l.amount-P.pay))
        row(u,185,396,474,"Time saved",savedTime)
        row(u,719,254,474,"Available cash",money(d.cash))
        row(u,719,325,474,"Total payment today",money(P.pay))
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
    pair(u,368,"Final payment",l.monthsLeft and "Month "..(d.month+l.monthsLeft) or "—",
        left and (left==0 and "Today" or "Month "..(d.month+left)) or "—")
    pair(u,431,"Remaining interest",l.total and money(l.total-l.amount) or "—",nextInterest and money(nextInterest) or "—")
    row(u,719,504,617,"Time saved",savedTime)
    row(u,719,565,617,"Interest saved",savedMoney,C.mint)
    notice(m,valid and (full and "Full payment" or "Next payment") or "Payment amount",msg,not valid)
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
        dialog(m,u,"Review refinancing","Refinancing adds one agreement and keeps your payment history. Your score can decrease at month-end.")
        row(u,185,254,474,"Current "..intervals[old.step]:lower().." payment",money(old.payment))
        row(u,185,325,474,"New "..intervals[q.step]:lower().." payment",money(q.payment))
        row(u,185,396,474,(same and intervals[q.step] or "Monthly").." payment change",change(diff),tone(diff))
        row(u,719,254,474,"Available cash",money(d.cash))
        row(u,719,325,474,"Refinancing fee",money(q.fee))
        row(u,719,396,474,"Cash after refinancing",money(d.cash-q.fee),C.mint)
        row(u,185,480,1008,"Net Loan Cost (includes fee)",change(q.netCost),tone(q.netCost))
        row(u,185,535,1008,"Collateral",added.." Added, "..removed.." Removed")
    else
        summary(u,{{"Available cash",money(d.cash),nil,445},{"Loan amount",money(q.amount),nil,445},{"Cash after loan",money(d.cash+q.amount),C.mint,450}})
        for i,label in ipairs({"Payment details","Loan cost","Collateral"}) do card(u,20+(i-1)*452,183,436,465,label) end
        row(u,41,265,395,"First payment","In "..term(q.step))
        row(u,41,342,395,"Frequency",intervals[q.step])
        row(u,41,419,395,"Payment amount",money(q.payment))
        row(u,41,496,395,"Term",term(q.term))
        row(u,493,265,395,"Annual interest rate",q.rate.."%")
        row(u,493,342,395,"Total interest",money(q.totalInterest))
        row(u,493,419,395,"Early repayment fee",money(0))
        row(u,493,496,395,"Total repayment",money(q.amount+q.totalInterest))
        row(u,945,265,395,"Items selected",#q.items)
        row(u,945,342,395,"Resale value",money(q.resale))
        row(u,945,419,395,"Collateral limit",F.rating(d.score).limit.."%")
        row(u,945,496,395,"Collateral value",money(q.cap))
    end
    if q.excess then notice(m,"Excess collateral","The collateral value exceeds the loan by "..money(q.cap-q.amount)..".") end
    notice(m,"Collateral","Equipment used as collateral cannot be sold or traded until it is released.")
    action(m,"primary",q.replace and "Accept refinancing" or "Accept loan",function() go(m,"accept") end)
end
local function newEditor(m)
    local pay=m.page=="payment"
    local cap=pay and P.loan.amount or V.capacity()
    return LFSOAmount.new(pay and P.pay or P.amount,pay,cap,P.data.cash)
end
function V.amountField(m,u,x,y,w,label,value)
    u:box(x,y,w,57,C.inset)
    u:line(x+16,y+16,w*.56,label,19)
    u:line(x+w*.56,y+14,w*.44-15,m.typed and m.typed.digits=="" and "—" or money(value),22,C.mint,"right")
    u:field(m.page=="new" and "amount" or "pay",x,y,w,57,function()
        if m.gamepad then m.pad=newEditor(m) else m.typed=nil end
    end)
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
    u.fields,u.byId,u.track={},{},nil
    u:box(0,0,1380,760,C.black)
    u:box(406,10,568,740,C.bg)
    u:box(406,10,568,72,C.tile)
    u:line(437,31,300,a.payment and "Payment amount" or "Loan amount",26)
    u:line(738,39,203,"Whole units",17,C.muted,"right")
    u:box(436,104,508,70,C.inset)
    u:line(454,117,471,a.digits=="" and "—" or money(a.value),34,C.white,"right")
    local missing=not a.payment and a.maximum==0
    local ink=missing and C.amber or a.value>a.maximum and C.red or C.mint
    u:line(439,195,310,a.payment and "Full payoff amount" or "Max Available Loan",19,ink)
    u:line(754,195,184,missing and "—" or money(a.maximum),19,ink,"right")
    if a.payment and a.value>a.cash then u:line(440,224,490,"Insufficient cash",16,C.red) end
    for i=0,9 do
        local ix=i==0 and 10 or i-1
        local x,y=437+173*(ix%3),256+75*floor(ix/3)
        u:button("key"..i,x,y,160,64,tostring(i),function() a.key=i a:enter(i) end,a.key==i)
    end
    u:box(406,566,568,184,C.inset)
    u:box(460,609,27,9,C.mint)
    u:box(469,600,9,27,C.mint)
    u:box(471,611,5,5,C.inset)
    u:line(504,603,91,"Move",18,C.mint)
    u:line(603,604,163,"A   Enter digit",18)
    u:line(774,604,181,"X   Backspace",18)
    u:button("acceptPad",477,666,204,54,"Y   Accept",a:valid() and function() V.acceptAmount(m) end or nil,true)
    u:button("cancelPad",699,666,204,54,"B   Cancel",function() m.pad=nil end)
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
    elseif page=="offer" then P:send("edit")
    elseif page=="confirm" then
        if P.loan.state=="settling" then visit(m,"recovery","asset1")
        else P.screen="detail" m.lastScreen="detail" P:build() open(m,"payment","pay") end
    elseif page=="payment" or page=="order" or page=="recovery" or (page=="new" and P.loan) then
        visit(m,"detail","primary")
    elseif page=="detail" then
        local index=m.loanIndex or 1
        tab(m,"loans")
        m.loanIndex,m.focus=index,"loan"..index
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
        if key then tab(m,key) else return false end
    else return false end
    return true
end
local pages={home=overview,loans=loans,credit=report,new=funding,detail=detail,
    payment=payment,confirm=payment,offer=offer,collateral=assets,order=assets,recovery=assets}
function V.build(m)
    local d=P.data
    m.messages,m.primary,m.secondary={},nil,nil
    m.primaryText,m.secondaryText=nil,nil
    local u=LFSOControls.new()
    m.ui=u
    u:box(0,0,1380,760,C.bg)
    if not d or P.waiting then
        m.pad,m.typed,m.drag,m.pressed=nil,nil,nil,nil
        if not d then
            m.priorChecked,m.priorOrder,m.lastData,m.lastScreen=nil,nil,nil,nil
            m.focus,m.page,m.underlay=nil,nil,nil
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
    header(m,u)
    pages[m.page](m,u,d)
    if m.page=="confirm" or (m.page=="offer" and P.offer.replace) then return end
    m.underlay=nil
    if #m.messages==0 then notice(m,"Farm finance","Review the values before you confirm.") end
    m.msg=min(m.msg or 1,#m.messages)
    local message=m.messages[m.msg]
    u:box(20,667,1340,75,message[3] and C.alert or C.info)
    local ink=message[3] and C.red or C.blue
    u:box(20,667,5,75,ink)
    u:line(41,691,233,(message[3] and "!   " or "")..message[1],20,ink)
    u:box(289,682,1,45,C.edge)
    u:line(311,691,852,message[2],19)
    if #m.messages>1 then
        u:box(1181,680,159,49,C.inset)
        u:line(1190,693,141,"<    "..m.msg.." / "..#m.messages.."    >",18,C.mint,"center")
        u:field("message",1181,680,159,49,nil,function(step) m.msg=(m.msg-1+step)%#m.messages+1 end)
    end
    if m.pad then keypad(m,u) return end
    if not u.byId[m.focus] then
        m.focus=u.fields[1] and u.fields[1].id or nil
    end
    if m.gamepad and m.focus then
        local f=u.byId[m.focus]
        local x=(m.page=="home" or m.page=="loans" or m.page=="credit") and 544 or 742
        -- Left stick and D-pad hints share the same positions on all forms.
        u:box(x-130,16,24,20,C.edge)
        u:box(x-127,13,18,26,C.edge)
        u:box(x-125,16,14,18,C.mint)
        u:box(x-127,19,18,12,C.mint)
        u:line(x-128,17,20,"L",14,C.bg,"center")
        u:line(x-96,16,80,"Focus",18,C.muted)
        local hint=f and (f.adjust and "Change" or f.scroll and "Scroll")
        if hint then
            u:box(x,22,24,8,C.mint)
            u:box(x+8,14,8,24,C.mint)
            u:box(x+10,24,4,4,C.bg)
            u:line(x+35,16,115,hint,18,C.muted)
        end
    end
end
