-- The panel renders a server snapshot. It never changes a farm balance.
LFSOPanel = {visible=false}
local P = LFSOPanel
local names = {"OPEN","UP","DOWN","LEFT","RIGHT","SELECT","BACK"}
local F,steps = LFSOFinance,{1,3,12}
local increments = {100,10000,100000,1000000,10000000}
-- U05. Convert integer cents only at the display boundary. Never feed the
-- formatted amount back into a payment, quote or collateral calculation.
local function formatUnits(units)
    if g_i18n and g_i18n.formatMoney then return g_i18n:formatMoney(units,0) end
    return string.format("%.0f",units)
end
function P.wholeUnits(cents)
    local units=math.floor((math.abs(cents)+50)/100)
    if cents<0 and units>0 then units=-units end
    return units
end
function P.money(cents)
    return formatUnits(P.wholeUnits(cents))
end
function P.loanLimit(cents)
    return formatUnits(math.floor(cents/100))
end
function P.moneyChange(cents)
    return (cents>=50 and "+" or "")..P.money(cents)
end
local money = P.money
-- Share the same short messages between the menu and the field shortcut.
local text = {
    noEquipment="No eligible equipment.",
    select="Select equipment to secure the loan.",
    short="Select more collateral.",
    fee="Insufficient cash for the refinancing fee.",
    order="Item 1 sells first.",
    credit="You keep your payment history. Your score can fall at month-end.",
    cargo="Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses.",
    payoff="Payment stops repossession. The default stays on record.",
    blocked="Clear the default first.",
    cash="Insufficient cash.",
    review="Review the loan again.",
    selection="Check the collateral.",
    amount="Check the payment amount."
}
P.text = text

-- Group replies only when the same action corrects the problem. Keep
-- server responses intact for validation and pass unknown errors through.
local replies = {
    ["Invalid selection"]=text.selection, ["Invalid item"]=text.selection,
    ["Check the collateral"]=text.selection,
    ["Request expired"]=text.review, ["Offer expired"]=text.review,
    ["Loan changed"]=text.review,
    ["Insufficient collateral"]=text.short,
    ["Insufficient cash. Review the amount again."]=text.cash,
    ["Cash changed. Review the new balance before confirming."]="Cash changed. Check the balance.",
    ["Insufficient cash for the refinancing fee"]=text.fee,
    ["Clear the default first"]=text.blocked,
    ["Purchase financing requires a verified purchase"]="Purchase verification required.",
    ["Only full payoff can cancel a pending sale"]="Pay in full to stop repossession.",
    ["Farm changed"]="Reopen finance.",
    ["View expired. Reopen finance."]="Reopen finance."
}
function P.reply(message)
    return replies[message] or message
end

function P.excess(q)
    return "The collateral value exceeds the loan by "..money(q.cap-q.amount).."."
end

function P.nextTerms(score)
    local band=F.nextRating(score)
    if band then
        return "At "..band.min.." points, new loans have "..band.rate.."% interest and a collateral limit of "..band.limit.."%."
    end
end

function P.defaultNotice(l,d,label,by)
    label=label or "Loan #"..l.id.." in default"
    if l.state=="shortfall" then return label..". Pay the remaining "..money(l.amount).."." end
    if l.deadline<=d.month then return label..". The server will retry repossession at month-end." end
    return label..". Pay "..money(l.amount).." by "..(by or "the end of this month").." to stop repossession."
end

-- Format elapsed time at the display boundary. Calendar dates and counts
-- have separate formats. All finance durations use whole months internally.
function P.duration(n)
    local y,m=math.floor(n/12),math.floor(n%12)
    local part=m==1 and "1 month" or m.." months"
    if y==0 then return part end
    local whole=y==1 and "1 year" or y.." years"
    return m==0 and whole or whole.." "..part
end

-- The final Message Bar page is informational. Share it with the field
-- shortcut. A different field can change its text without adding a page.
P.context={
    home={"Overview","Scheduled payments are due at month-end."},
    loans={"Loans","Loans appear from oldest to newest."},
    credit={"Credit report","The five credit factors determine your score."},
    equipment={"Available equipment","Adjusted Value shows how much each item can secure."},
    new={"Cash loan","You can enter the amount or select collateral first."},
    refinance={"Refinancing","The new loan replaces the current loan."},
    term={"Loan term","A longer term can lower payments and increase total interest."},
    frequency={"Payment frequency","Annual payments require a term of at least 2 years."},
    collateral={"Collateral","Only selected equipment secures the loan."},
    order={"Sale order",text.order},
    detail={"Current loan","Remaining repayment includes the balance and interest."},
    recovery={"Repossession","Sale estimates use resale value."},
    payment={"Make a payment","You can review the effect of a payment before you confirm."},
    offer={"Review cash loan","The farm receives the funds when you accept."},
    confirm={"Confirm payment","Confirm to deduct the payment from farm cash."}
}
function P.summaryPage(screen,loan,field)
    if screen=="new" then
        if field=="term" or field=="frequency" or field=="collateral" then return P.context[field] end
        if loan then return P.context.refinance end
    elseif screen=="offer" and loan then return P.context.refinance
    elseif screen=="detail" and loan and loan.state=="settling" then return P.context.recovery end
    return P.context[screen]
end
local function schedule(amount,step)
    return money(amount)..(step == 1 and " monthly" or step == 3 and " quarterly" or " annually")
end
local function cycle(i,d,list) return (i-1+d)%#list+1 end

function P:register()
    if self.events or not g_inputBinding then return end
    self.events = {}
    for _,key in ipairs(names) do
        local action = InputAction["LFSO_"..key]
        local _,id = g_inputBinding:registerActionEvent(action,self,self.action,false,true,false,key=="OPEN")
        if id then
            self.events[key] = id
            g_inputBinding:setActionEventTextVisibility(id,false)
        end
    end
end
function P:rebind()
    if self.frame then
        -- The menu owns this view. Replacing field bindings must not discard the offer.
        g_inputBinding:removeActionEventsByTarget(self)
        self.events = nil
        self:register()
        return
    end
    self:stop()
    self:register()
end
function P:toggle(on,frame)
    local previous = self.frame
    self.frame = on and frame or nil
    if not on and self.visible and (g_server or g_client) then LFSORuntime:send(self.openId or 0,"close") end
    self.fieldUI,self.noticeBody,self.noticeStart=nil,nil,nil
    self.messageScreen,self.firstNotice,self.messageIndex=nil,nil,1
    self.visible = on
    self.openId=nil
    if on and not g_server then
        self.nextOpen=(self.nextOpen or 0)%999999999+1
        self.openId=self.nextOpen
    end
    self.selectionRank,self.resale,self.reloading=nil,nil,nil
    self.token,self.byKey = 0,nil
    self.checked,self.order,self.terms,self.amount,self.pay=nil,nil,nil,nil,nil
    self.rows,self.selected,self.data,self.loan,self.offer,self.waiting = {},{},nil,nil,nil,false
    self.index = 1
    self.heading,self.note,self.screen = nil,nil,nil
    if previous and previous ~= self.frame then previous:refresh() end
    for k,id in pairs(self.events or {}) do
        if k ~= "OPEN" then g_inputBinding:setActionEventActive(id,on and not frame) end
    end
    if on then self:send("view") end
end
function P:stop()
    if self.events and g_inputBinding then
        self.visible = false
        self:toggle(false)
        g_inputBinding:removeActionEventsByTarget(self)
    end
    self.events,self.visible = nil,false
end
function P:send(op,s)
    self.waiting = true
    if self.frame then self.frame:refresh() end
    LFSORuntime:send(op=="view" and (self.openId or 0) or self.token,op,s)
end
function P:receive(data)
    if not self.visible then return end
    -- An earlier tab may still have a reply in flight when the menu reopens.
    if self.openId and data.openId~=self.openId then return end
    if data.changed and (self.waiting or data.changed~=self.token) then return end
    if data.itemsFrom then
        if data.itemsFrom~=self.token or not self.data or self.data.farm~=data.farm then
            self:send("view")
            return
        end
        data.items=self.data.items
    end
    self:readView(data)
    if self.frame then self.frame:refresh() end
end

-- Preserve the player's order by permanent ID. Append newly eligible items in
-- server price order. An ID which disappeared cannot transfer its check mark.
local function remap(before,after,order,checked,loan)
    local map,list,marks={}, {}, {}
    for i,item in ipairs(after) do
        if item.lock==0 or (loan and item.lock==loan.id) then map[item.key]=i end
    end
    for _,i in ipairs(order) do
        local key=before[i].key
        local pos=map[key]
        if pos then
            list[#list+1]=pos
            marks[pos]=checked[i]
            map[key]=nil
        end
    end
    for i,item in ipairs(after) do
        if map[item.key] then list[#list+1]=i end
    end
    return list,marks
end

local function restoreDraft(self,prior,screen,loan)
    local m,d=self.frame,self.data
    local old=loan and F.find(d,loan.id)
    local editingPayment=d.changed and m and m.page=="payment"
    if (screen=="confirm" or editingPayment) and old and old.state==loan.state then
        self.loan=old
        self.pay=old.state=="settling" and old.amount or math.min(old.amount,self.pay)
        if old.state=="active" and old.past==0 then
            old.monthsLeft,old.total,old.paymentCount=F.remaining(old,d.month)
        end
        self.screen=old.state=="settling" and "recovery" or "detail"
        if m and old.state~="settling" then
            m.lastData,m.lastScreen,m.page,m.focus=d,"detail","payment","pay"
            m.msg,m.pad,m.typed,m.underlay=1,nil,nil,nil
        end
        return
    end
    if (screen~="new" and screen~="offer") or d.blocked then return end
    if loan and (not old or not old.remaining or old.remaining+24<F.durations[old.kind][1]) then return end
    local term,step,amount,order,checked=self.terms[self.term],self.step,self.amount,self.order,self.checked
    local editing=m and m.page=="collateral"
    local key=editing and order[m.asset] and prior.items[order[m.asset]].key
    self:beginDraft(old)
    if old then
        old.monthsLeft,old.total,old.paymentCount=F.remaining(old,d.month)
    else self.amount=amount end
    for i,v in ipairs(self.terms) do if v==term then self.term=i end end
    self.step=self.terms[self.term]==12 and math.min(step,2) or step
    self.order,self.checked=remap(prior.items,d.items,order,checked,old)
    if editing then
        m.priorOrder,m.priorChecked=remap(prior.items,d.items,m.priorOrder,m.priorChecked,old)
        m.asset=1
        for i,index in ipairs(self.order) do if d.items[index].key==key then m.asset=i end end
        m.focus="asset"..m.asset
    end
    if m and (editing or m.page=="new") then
        m.lastData,m.lastScreen,m.drag,m.pressed,m.msg=d,"new",nil,nil,1
    end
end

function P:readView(data)
    if data.refresh then
        self.reloading=true
        self:send("view")
        return
    end
    local prior,screen,loan=self.data,self.screen,self.loan
    local update=data.changed or data.reviewAgain or self.reloading
    self.reloading=nil
    if data.error or data.farm ~= g_currentMission:getFarmId() then
        self.byKey,self.checked,self.order,self.selected=nil,nil,nil,{}
        self.amount,self.pay,self.terms,self.selectionRank,self.resale=nil,nil,nil,nil,nil
    end
    self.waiting,self.token = false,data.token
    self.critical = false
    if data.error or data.farm ~= g_currentMission:getFarmId() then
        self.data,self.offer,self.loan = nil,nil,nil
        self.rows,self.heading,self.note = {},"Finance unavailable",P.reply(data.error or "Farm changed")
        return
    end
    if data.credit then
        if not self.data then return end
        self.data.credit = data.credit
        self.screen,self.index = "credit",1
        return
    end
    if data.edit then
        if not self.data or not self.offer then return end
        self.offer,self.screen,self.index = nil,"new",self.loan and 5 or 6
        self:build()
        return
    end
    if data.offer and not self.data then return end
    if data.offer then
        if data.cash then self.data.cash=data.cash end
        self.data.message=nil
        self.offer,self.screen = data.offer,"offer"
    else
        self.data,self.loan,self.offer,self.screen = data,nil,nil,"home"
        self.messageIndex=1
        local available,count,balance,overdue=0,0,0,0
        if prior and prior.items==data.items and data.itemsFrom then
            available,count=prior.overview.resale,prior.overview.count
        else
            self.byKey={}
            for _,item in ipairs(data.items) do
                self.byKey[item.key]=item
                if item.lock==0 then available,count=available+item.value,count+1 end
            end
        end
        for _,loan in ipairs(data.loans) do
            if loan.state ~= "active" then data.blocked = true end
            balance = balance+loan.amount
            overdue = overdue+(loan.state == "active" and loan.past or loan.amount)
        end
        data.overview = {resale=available,available=money(available),count=count,balance=money(balance),overdue=money(overdue)}
        if update and prior and prior.farm==data.farm then
            if screen=="offer" and not data.reviewAgain then
                data.message=text.review
            end
            restoreDraft(self,prior,screen,loan)
            if self.screen~="home" and data.message and data.message~="" then
                -- The form recalculates these warnings from the updated values.
                -- A stored copy would stay on screen after the player fixes them.
                local reason=P.reply(data.message)
                local onForm=self.screen=="new" and (reason==text.fee or reason==text.short
                    or (reason==text.cash and self.loan) or (reason==text.selection and #self.order==0))
                local onPayment=self.frame and self.frame.page=="payment" and reason==text.cash
                    and self.pay and self.pay>data.cash
                if not onForm and not onPayment then
                    data.reviewNotice=reason
                end
                data.message=nil
            end
        end
        if self.screen=="home" then
            self.order,self.checked,self.terms,self.amount,self.pay=nil,nil,nil,nil,nil
            self.selected,self.selectionRank,self.resale={},nil,nil
        end
    end
    self.index = 1
    self:build()
    if self.frame and self.frame.pad and self.screen=="new" then
        self.frame.pad.maximum=F.capacity(self.data.score,self.resale)
        self.frame.pad.cash=self.data.cash
    end
end
function P:beginDraft(loan)
    self.loan,self.offer,self.selected = loan,nil,{}
    self.screen,self.index,self.step,self.inc = "new",1,1,3
    self.amount = loan and loan.amount or 1000000
    self.terms,self.order,self.checked = {},{},{}
    for _,term in ipairs(F.durations[loan and loan.kind or "cash"]) do
        if not loan or term <= loan.remaining+24 then self.terms[#self.terms+1] = term end
    end
    self.term = math.min(2,#self.terms)
    local indices = {}
    for i,item in ipairs(self.data.items) do indices[item.key] = i end
    if loan then
        for _,key in ipairs(loan.items) do
            local i = indices[key]
            if i then
                self.order[#self.order+1] = i
                self.checked[i] = true
            end
        end
    end
    for i,item in ipairs(self.data.items) do
        if item.lock == 0 then self.order[#self.order+1] = i end
    end
end

function P:canReview()
    local fee=F.refinanceFee(self.loan,self.amount)
    return self.amount>=100 and self.amount<=1000000000000
        and self.amount<=F.capacity(self.data.score,self.resale)
        and (not self.loan or self.data.cash>=fee)
end

function P:build()
    if self.screen=="new" then
        self.selected,self.selectionRank,self.resale={},{},0
        for _,i in ipairs(self.order) do
            if self.checked[i] then
                self.selected[#self.selected+1]=i
                self.selectionRank[i]=#self.selected
                self.resale=self.resale+self.data.items[i].value
            end
        end
    end
    -- Only the field shortcut displays the compact rows. The game menu
    -- operates on the draft directly and draws only visible equipment.
    if self.frame then return end
    local rows,d = {},self.data
    local function row(a,b,op,ref) rows[#rows+1]={a=a,b=b or "",op=op,ref=ref} end
    self.note,self.critical = "",false
    local notices,defaults={},0
    local rating = F.rating(d.score)
    if self.screen == "home" then
        self.heading = "Credit score  "..d.score.." / 850   "..rating.name.."     |     Cash  "..money(d.cash)
        for _,l in ipairs(d.loans) do
            if l.state == "settling" then notices[#notices+1] = P.defaultNotice(l,d) end
        end
        for _,l in ipairs(d.loans) do
            if l.state == "shortfall" then notices[#notices+1] = P.defaultNotice(l,d) end
        end
        defaults = #notices
        if d.message and d.message ~= "" then notices[#notices+1] = P.reply(d.message) end
        local eligible,overdue
        for _,l in ipairs(d.loans) do
            if l.state == "active" and l.past > 0 then
                overdue=true
                notices[#notices+1] = "Loan #"..l.id.." overdue. Pay "..money(l.past).."."
            elseif not eligible and l.remaining and F.durations[l.kind][1] <= l.remaining+24 then
                eligible=l
            end
        end
        if defaults == 0 then
            row("New cash loan",rating.rate.."% annual interest","new")
            if not overdue then
                notices[#notices+1] = eligible and "You can refinance loan #"..eligible.id.."." or P.nextTerms(d.score)
            end
        end
        for _,l in ipairs(d.loans) do
            local status = l.state ~= "active" and "In default" or l.past > 0 and "Overdue" or "Current"
            row("#"..l.id.."   "..l.kind.."   /   "..status,money(l.amount),"detail",l)
        end
        if #d.loans == 0 then row("No outstanding loans") end
    elseif self.screen == "new" then
        local term = self.terms[self.term]
        local cap = F.capacity(d.score,self.resale)
        local covered = self:canReview()
        local maximum = #self.selected == 0 and "—" or P.loanLimit(cap)
        self.heading = (self.loan and "Refinance loan #"..self.loan.id or "New cash loan").."    |    Max Available Loan  "..maximum
        row("Credit score  "..d.score.." / 850",rating.rate.."% interest   /   "..rating.limit.."% collateral limit")
        row("Loan term",P.duration(term),"term")
        row("Payment frequency",({"Monthly","Quarterly","Annual"})[self.step],"step")
        if not self.loan then row("Amount adjustment",money(increments[self.inc]),"inc") end
        row("Loan amount",money(self.amount),not self.loan and "amount" or nil)
        row(self.loan and "Review refinancing" or "Review loan",#self.selected.." selected",covered and "quote" or nil)
        for pos,i in ipairs(self.order) do
            local mark = self.checked[i] and "[X]  " or "[ ]  "
            row(pos.."   "..mark..d.items[i].name,money(d.items[i].value),"item",i)
        end
        if #self.order==0 then self.note=text.noEquipment
        elseif #self.selected==0 then self.note=text.select
        elseif self.amount>cap then self.note,self.critical=text.short,true
        elseif not covered then self.note,self.critical=text.fee,true
        elseif #self.selected>1 then self.note=text.order end
    elseif self.screen == "offer" then
        local q = self.offer
        self.heading = "Review   /   "..q.kind.."     |     Annual interest rate  "..q.rate.."%"
        local funded=not q.replace or d.cash>=q.fee
        row(q.replace and "Accept refinancing" or "Accept loan",money(q.amount),funded and "accept" or nil)
        if q.replace then
            row("Current payment",schedule(F.nextPayment(self.loan,d.month),self.loan.step))
            if (q.earlyFee or 0)>0 then row("Early repayment fee",money(q.earlyFee)) end
            row("Refinancing fee",money(q.fee-(q.earlyFee or 0)))
            row("Cash after refinancing",money(d.cash-q.fee))
            row("Net Loan Cost",P.moneyChange(q.netCost))
            self.note = text.credit
            if q.excess then row("Collateral above loan",money(q.cap-q.amount)) end
            if not funded then self.note,self.critical=text.fee,true end
        else
            row("Cash after loan",money(d.cash+q.amount))
            if q.excess then self.note = P.excess(q) end
        end
        row("Loan term",P.duration(q.term))
        row(q.replace and "New payment" or "Payment",schedule(q.payment,q.step))
        row("First payment","In "..P.duration(q.due-d.month))
        row("Total interest",money(q.totalInterest))
        row("Collateral",#q.items==1 and "1 item" or #q.items.." items")
        row("Combined resale value",money(q.resale))
        row("Collateral value",money(q.cap))
    elseif self.screen == "order" then
        self.heading = "Collateral sale order   /   Loan #"..self.loan.id
        row("Save sale order","","saveorder")
        for pos,i in ipairs(self.order) do
            local key = self.loan.items[i]
            row(pos.."   "..(self.byKey[key] and self.byKey[key].name or "Unavailable"),"","move",i)
        end
    else
        local l = self.loan
        self.heading = "Loan #"..l.id.."     |     "..l.kind
        if self.screen == "confirm" then
            local fee=F.earlyFee(l,self.pay)
            local total=self.pay+fee
            row("Confirm payment",money(total),total<=d.cash and "confirm" or nil)
            if fee>0 then row("Early repayment fee",money(fee)) end
            row("Cash after payment",money(d.cash-total))
            row("Balance after payment",money(l.amount-self.pay))
            if l.state == "settling" then self.note = text.payoff end
        elseif self.screen == "recovery" then
            self.heading = "Repossession   /   Loan #"..l.id
            row("Pay in full",money(l.amount),"payoff")
            row("Cash after payoff",money(d.cash-l.amount))
            row("Repossession",l.deadline <= d.month and "Recovery incomplete" or "End of this month")
            local total = 0
            for pos,key in ipairs(l.items) do
                local value = self.byKey[key] and self.byKey[key].value
                local marked = total < l.amount
                row(pos.."   "..(self.byKey[key] and self.byKey[key].name or "Unavailable"),marked and "Marked for repossession" or "")
                if marked then total = total+(value or 0) end
            end
            row("Estimated sale proceeds",money(total))
            row("Estimated cash returned",money(math.max(0,total-l.amount)))
            self.note,self.critical = text.cargo,true
        else
            if l.state == "settling" then
                row("View repossession",money(l.amount),"recovery")
                self.note,self.critical = P.defaultNotice(l,d),true
            else
                row("Pay in full",money(l.amount),"payoff")
                if l.past > 0 and l.state == "active" then row("Pay overdue amount",money(l.past),"catchup") end
                row("Amount adjustment",money(increments[self.inc]),"inc")
                row("Make a payment",money(self.pay),"partial")
            end
            row("Annual interest rate",l.rate.."%")
            if l.state == "active" then
                row("Next payment",schedule(l.past>0 and l.past or F.nextPayment(l,d.month),l.step))
                row("Next due",l.due > d.month and "In "..P.duration(l.due-d.month) or "Overdue")
                if l.oldest then row("Time until default",P.duration(l.oldest+3-d.month)) end
                if l.remaining and l.remaining+24 >= F.durations[l.kind][1] and not d.blocked then
                    row("Refinance loan","Review terms","refinance")
                else row("Refinancing","Unavailable") end
                if #l.items>1 then row("Collateral","Change collateral sale order","order") end
            end
            for pos,key in ipairs(l.items) do row("Collateral "..pos,self.byKey[key] and self.byKey[key].name or "Unavailable") end
        end
    end
    if d.reviewNotice and (self.screen=="new" or self.screen=="detail") and not self.critical then
        notices[#notices+1]=d.reviewNotice
        defaults=#notices
    end
    if self.note~="" then
        notices[#notices+1]=self.note
        if self.critical then defaults=#notices end
    end
    local summary=P.summaryPage(self.screen,self.loan)
    if summary then notices[#notices+1]=summary[2] end
    if self.messageScreen~=self.screen or self.firstNotice~=notices[1] then self.messageIndex=1 end
    self.messageScreen,self.firstNotice=self.screen,notices[1]
    self.messageIndex=math.max(1,math.min(self.messageIndex or 1,#notices))
    self.critical=self.messageIndex<=defaults
    self.note=notices[self.messageIndex] or ""
    if #notices>1 then
        notices.urgent=defaults
        row("Message Bar",self.messageIndex.." / "..#notices,"message",notices)
    end
    self.index=math.min(self.index,#rows)
    self.rows = rows
end
function P:action(action)
    if self.frame or (g_gui and g_gui:getIsGuiVisible()) then return end
    self:navigate(action)
end
function P:navigate(action)
    local a = InputAction
    if action == a.LFSO_OPEN then self:toggle(not self.visible) return end
    if not self.visible or self.waiting or not self.data then return end
    if self.data.farm ~= g_currentMission:getFarmId() then self:toggle(false) return end
    if action == a.LFSO_BACK then
        if self.screen == "home" then self:toggle(false) return end
        if self.screen == "offer" then self:send("edit") return end
        self.data.reviewNotice=nil
        local back = {confirm=self.loan and self.loan.state=="settling" and "recovery" or "detail",
                      recovery="detail",order="detail",new=self.loan and "detail" or "home"}
        self.screen,self.index = back[self.screen] or "home",1
    elseif action == a.LFSO_UP or action == a.LFSO_DOWN then
        self.index = cycle(self.index,action == a.LFSO_UP and -1 or 1,self.rows)
        return
    else
        local entry = self.rows[self.index]
        if not entry then return end
        return self:execute(entry.op,entry.ref,action)
    end
    self:build()
end

function P:execute(op,ref,action)
    local a=InputAction
    if op=="term" or op=="step" or op=="amount" or op=="partial" or op=="quote"
        or (op=="item" and action==a.LFSO_SELECT) then
        self.data.reviewNotice=nil
    end
    local change = action == a.LFSO_LEFT and -1 or 1
    local inc = increments[self.inc or 3]
    if op == "message" then
        -- Page changes in the field shortcut do not rebuild the equipment list.
        self.messageIndex = cycle(self.messageIndex,change,ref)
        self.note,self.critical=ref[self.messageIndex],self.messageIndex<=ref.urgent
        self.rows[self.index].b=self.messageIndex.." / "..#ref
        self.fieldUI=nil
        return
    elseif (op == "item" or op == "move") and action ~= a.LFSO_SELECT then
        for pos,i in ipairs(self.order) do
            if i == ref then
                local other = pos+change
                if self.order[other] then
                    self.order[pos],self.order[other] = self.order[other],i
                    self.index = self.index+change
                end
                break
            end
        end
    elseif op == "term" then
        self.term = cycle(self.term,change,self.terms)
        if self.terms[self.term]==12 then self.step = math.min(2,self.step) end
    elseif op == "step" then
        self.step = cycle(self.step,change,self.terms[self.term]==12 and {1,3} or steps)
    elseif op == "inc" then self.inc = cycle(self.inc,change,increments)
    elseif op == "amount" then self.amount = math.max(100,math.min(1000000000000,self.amount+change*inc))
    elseif op == "partial" and action ~= a.LFSO_SELECT then
        self.pay = math.min(self.loan.amount,math.max(100,self.pay+change*inc))
    elseif action ~= a.LFSO_SELECT then return
    elseif op == "new" then self:beginDraft(nil)
    elseif op == "refinance" then self:beginDraft(self.loan)
    elseif op == "recovery" then self.screen,self.index = "recovery",1
    elseif op == "order" then
        self.order,self.screen,self.index = {},"order",1
        for i in ipairs(self.loan.items) do self.order[i]=i end
    elseif op == "saveorder" then
        self:send("order",self.loan.id.."|"..table.concat(self.order,","))
        return
    elseif op == "detail" then
        self.loan,self.inc,self.index,self.screen = ref,3,1,"detail"
        self.pay = math.min(100000,ref.amount)
    elseif op == "item" then
        if self.checked[ref] or #self.selected < 128 then
            self.checked[ref] = not self.checked[ref]
        end
    elseif op == "quote" then
        if not self:canReview() then return end
        local term,step = self.terms[self.term],steps[self.step]
        local fields = self.loan and {self.loan.id,term,step} or {"cash",self.amount,0,term,step}
        self:send(self.loan and "refinance" or "quote",table.concat(fields,",").."|"..table.concat(self.selected,","))
        return
    elseif op == "accept" then self:send("accept") return
    elseif op == "payoff" or op == "catchup" or op == "partial" then
        if op == "payoff" then self.pay = self.loan.amount end
        if op == "catchup" then self.pay = self.loan.past end
        self.index,self.screen = 1,"confirm"
    elseif op == "confirm" then
        self:send("pay",self.loan.id..","..self.pay)
        return
    end
    if not self.frame or op=="item" then self:build() end
end

-- The field shortcut uses the same text layout and colors as the menu.
-- It can also run when the menu texture is unavailable.
local function fieldView(panel,ratio)
    local u,c=LFSOControls.new(),LFSOControls.colors
    local w=math.min(.80,1.16/ratio)
    u.area={absPosition={(1-w)/2,.11},absSize={w,.78},aspect=ratio}
    u.rows,u.index,u.waiting=panel.rows,panel.index,panel.waiting
    u.heading,u.note,u.critical=panel.heading,panel.note,panel.critical
    u:box(0,0,1380,760,c.bg)
    u:box(0,0,1380,65,c.header)
    u:line(30,13,1300,"LFSO  /  Farm finance",30,c.white,nil,true)
    u:line(30,78,1320,panel.waiting and "Waiting for server" or panel.heading or "",23,c.white,nil,true)
    u:box(20,121,1340,496,c.tile)
    if not panel.waiting then
        local start=math.max(1,panel.index-10)
        for i=start,math.min(start+10,#panel.rows) do
            local y,entry=127+(i-start)*44,panel.rows[i]
            local active=i==panel.index
            if active then
                u:box(30,y,1320,42,c.lime)
                u:box(32,y+2,1316,38,c.focus)
            end
            u:line(46,y+8,685,entry.a,21,active and c.white or c.muted,nil,active)
            u:line(742,y+8,592,entry.b,21,active and c.mint or c.white,"right",true)
        end
        if panel.note and panel.note~="" then
            local first,y,height=#u.draws+1,640,LFSOControls.noticeHeight
            local frame=LFSOMenu and LFSOMenu.instance
            if frame then
                local size=frame:viewport().absSize
                u.area.noticeScale=math.min(size[1]*ratio/1380,size[2]/760)
            end
            u:box(20,y,1340,height,panel.critical and c.alert or c.info)
            u:box(20,y+4,4,height-8,panel.critical and c.red or c.blue)
            local left=46
            if frame and frame.art then
                u:icon(panel.critical and "warning" or "info",38,y+height/2-12,24,panel.critical and c.red or c.blue)
                left=76
            end
            u:noticeText(left,y,1334-left,panel.note,panel,panel.critical and c.red or c.white)
            u:alignNotice(first,y)
        end
    end
    u.prompts={gamepad=false}
    u:prompt(nil,"↑ / ↓","Move focus")
    u:prompt(nil,"← / →","Change value")
    u:prompt(nil,"Enter","Select")
    u:prompt(nil,"Backspace","Back")
    return u
end
function P:draw()
    if self.data and (self.data.farm ~= g_currentMission:getFarmId() or
        (g_currentMission.missionInfo.isMultiplayer and not g_currentMission:getHasPlayerPermission(Farm.PERMISSION.MANAGE_RIGHTS))) then
        self:toggle(false)
        return
    end
    if self.frame or (g_gui and g_gui:getIsGuiVisible()) then return end
    local u,ratio=self.fieldUI,g_screenAspectRatio or 16/9
    if not u or u.rows~=self.rows or u.index~=self.index or u.waiting~=self.waiting or u.area.aspect~=ratio
        or u.heading~=self.heading or u.note~=self.note or u.critical~=self.critical then
        u=fieldView(self,ratio)
        self.fieldUI=u
    end
    local frame=LFSOMenu and LFSOMenu.instance
    u:draw(u.area,nil,nil,frame and frame.art)
end
