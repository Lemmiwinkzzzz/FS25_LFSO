-- Run the menu and the server against an isolated copy of the host farm.
return function(menuFixture,farms,vehicle,vehicles,tractor)
    local R,G,P,C=LFSORuntime,LFSOFarm,LFSOPanel,LFSOCore
    local data=R.core.data.modules.finance.farms
    local saved,cash,price,n=data[1],farms[1].cash,tractor.getSellPrice,#vehicles
    local function no() return false end
    local function noop() end
    data[1]=C.unpack(C.pack(saved))
    local m=assert(LFSOMenu.instance)
    local F=LFSOFinance
    menuFixture.open=true
    g_inGameMenu.currentPage=m
    local function pad(on) menuFixture.gamepad=on end
    local function reopen()
        if P.visible then m:onFrameClose() end
        m:onFrameOpen()
        assert(m.page=="home")
    end
    local function cmd(key,value,analog)
        local action=InputAction["MENU_"..key]
        return g_gui:onMenuInput(action,value or 1,0,analog)
    end
    local function primary() return cmd("CANCEL") end
    local function secondary() return cmd("ACTIVATE") end
    local function accept() return cmd("ACCEPT") end
    local function back() return cmd("BACK") end
    local function click(id,position)
        local f=assert(m.ui.byId[id],id)
        local x,y=(f.x+f.w*(position or 0.5))/1380,1-(f.y+f.h/2)/760
        m:mouseEvent(x,y,true,false,1,false)
        m:mouseEvent(x,y,false,true,1,false)
    end
    local function typeAmount(n)
        pad(false)
        for d in tostring(n):gmatch(".") do assert(m:keyEvent(string.byte(d),0,0,true,false)) end
    end
    local function keys(n)
        pad(true)
        accept()
        for d in tostring(n):gmatch(".") do click("key"..d) end
        primary()
    end
    local function drawText(needle)
        for i,r in ipairs(m.ui.draws) do
            if i>(m.ui.layer or 0) and r.text and tostring(r.text):find(needle,1,true) then return m.ui.draws[i+1].text end
        end
    end

    -- U05. The currency formatter gets whole units. Calculations keep integer cents.
    local locale=g_i18n
    g_i18n={formatMoney=function(_,amount,precision)
        assert(precision==0 and amount==math.floor(amount))
        return string.format("%.0f $",amount)
    end}
    assert(P.money(0)=="0 $" and P.money(49)=="0 $" and P.money(50)=="1 $")
    assert(P.money(-49)=="0 $" and P.money(-50)=="-1 $" and P.money(-151)=="-2 $")
    assert(P.moneyChange(49)=="0 $" and P.moneyChange(50)=="+1 $")
    assert(P.money(1465067)=="14651 $" and P.loanLimit(F.capacity(655,1465067))=="11720 $")
    assert(P.money(1000000000000)=="10000000000 $")
    g_i18n=locale

    -- Test the server calendar and the relative-date fallback.
    local env=g_currentMission.environment
    assert(not G:calendar())
    for _,entry in ipairs({{8,42,3,10},{11,42,4,1},{1,42,3,3},{1,-30,3,9},{5,-30,4,1}}) do
        g_currentMission.environment={currentYear=3,currentPeriod=entry[1],daylight={latitude=entry[2]}}
        local year,month=G:calendar()
        assert(year==entry[3] and month==entry[4])
    end
    g_currentMission.environment=env
    F.anchor(data[1],3,10)
    reopen()
    local startup=R.core.sequence
    click("equipmentLink")
    assert(m.page=="equipment" and m.ui.byId.asset1 and not m.ui.byId.asset1.drag)
    back()
    assert(m.page=="home" and m.focus=="equipmentLink" and startup==R.core.sequence)
    -- Use a fractional cap on the overview, equipment page, cash form and keypad.
    tractor.getSellPrice=function() return 14650.67 end
    reopen()
    local cents=F.capacity(P.data.score,1465067)
    assert(cents==1172053)
    assert(drawText("Max Available Loan")=="11720")
    click("equipmentLink")
    local function checkEquipment()
        local cols={}
        for _,r in ipairs(m.ui.draws) do
            if r.text=="Resale Value" or r.text=="Adjusted Value" then cols[r.x]=r.text end
        end
        local amounts={}
        for _,r in ipairs(m.ui.draws) do
            if cols[r.x] and r.text and r.size==19 then amounts[cols[r.x]]=r.text end
        end
        assert(amounts["Resale Value"]=="14651" and amounts["Adjusted Value"]=="11721")
    end
    checkEquipment()
    assert(drawText("Max Available Loan")=="11720")
    back() primary() secondary() accept()
    checkEquipment()
    assert(drawText("Total resale value")=="14651" and drawText("Collateral value")=="11721")
    primary()
    assert(P.resale==1465067 and drawText("Max Available Loan")=="11720")
    click("amount") pad(true) accept()
    assert(m.pad.maximum==cents and drawText("Max Available Loan")=="11720")
    back()
    keys(11721)
    assert(not P:canReview() and not m.primary)
    keys(11720)
    assert(P:canReview() and m.primary)
    primary()
    assert(P.offer.cap==cents and P.offer.amount==1172000 and P.offer.resale==1465067)
    tractor.getSellPrice=price
    -- Revise a valid loan request with each input method.
    for _,method in ipairs({"keyboard","keypad"}) do
        reopen()
        local seq=R.core.sequence
        primary()
        typeAmount(90000)
        secondary()
        accept()
        primary()
        assert(not m.primary and not P:canReview() and #P.rows==0)
        click("amount")
        if method=="keyboard" then typeAmount(50000) else keys(50000) end
        assert(m.primary and P:canReview() and #P.rows==0)
        primary()
        assert(m.page=="offer" and R.core.sequence==seq+1)
        assert(drawText("First payment")=="November / Year 3")
        back()
    end
    -- Set collateral first. Check the year change for a quarterly payment.
    pad(false)
    tractor.getSellPrice=function() return 6000 end
    reopen()
    primary() secondary() accept() primary()
    click("amount") typeAmount(4000)
    click("frequency",0.94)
    local seq=R.core.sequence
    primary()
    assert(m.page=="offer" and R.core.sequence==seq+1 and P.offer.amount==400000)
    assert(drawText("First payment")=="January / Year 4")
    -- A market value change invalidates the offer. Do not fund or lose the selection.
    tractor.getSellPrice=function() return 4500 end
    primary()
    assert(m.page=="new" and P.amount==400000 and P.selected[1]==1 and not m.primary)
    assert(P.data.reviewAgain and G:cash(1)==cash*100 and #P.data.loans==1)
    assert(#m.messages==2 and m.messages[1][2]==P.text.short and m.messages[2]==P.context.new)
    click("amount") keys(3000)
    assert(m.primary and #m.messages==1 and m.messages[1]==P.context.new)
    primary()
    assert(m.page=="offer" and P.offer.amount==300000 and P.offer.resale==450000)
    -- A new valuation can still cover the loan. Warn once and retain
    -- the message through navigation until an edit or another review.
    tractor.getSellPrice=function() return 5000 end
    primary()
    assert(m.page=="new" and m.primary and #m.messages==2 and m.messages[1][2]=="Resale value changed")
    m:refresh()
    assert(#m.messages==2 and m.ui.byId.message and not m.messages[2][3])
    assert(m.focus=="amount")
    keys(2900)
    assert(m.primary and P.amount==290000 and #m.messages==1 and m.messages[1]==P.context.new)
    tractor.getSellPrice=price
    -- Draft, selection, and order preservation after unrelated change.
    local v=vehicle("new",1)
    v.getSellPrice=function() return 25000 end
    v.getName=function() return "3650" end
    v.getFullName=function() return "Farm Brand 3650" end
    local network,ref=NetworkUtil,411
    NetworkUtil={getObjectId=function(eq) if eq==v then return ref end end}
    reopen()
    primary() typeAmount(12000) secondary() accept() cmd("PAGE_NEXT")
    local other={uid=1,getIsServer=no,sendEvent=function(self,e) self.reply=C.unpack(e.payload) end}
    R:dispatch(other,"22|view|")
    assert(other.reply.items[1].key=="new" and other.reply.items[1].net==ref)
    assert(P.data.items[1].name=="Farm Brand 3650" and other.reply.items[1].name=="Farm Brand 3650")
    local first=other.reply.token
    local inventory,scans=G.inventory,0
    function G:inventory(id)
        scans=scans+1
        return inventory(self,id)
    end
    R:dispatch(other,other.reply.token.."|pay|1,100")
    G.inventory=inventory
    assert(scans==1 and not other.reply.items and other.reply.itemsFrom==first)
    assert(other.reply.loans[1].amount==9999900 and P.data.loans[1].amount==9999900)
    assert(m.page=="collateral" and P.amount==1200000 and P.selected[1]==1 and P.order[1]==2)
    -- The price change swaps server indices. The selected ID and row order must survive.
    local moving=m.ui.byId.asset2
    assert(moving.firstDraw)
    m:mouseEvent(125/1380,1-(moving.y+41)/760,true,false,1,false)
    local destination=1-(m.ui.byId.asset1.y+41)/760
    m:mouseEvent(125/1380,destination,false,false,0,false)
    assert(m.drag and m.drag.target==1 and P.order[1]==2)
    v.getSellPrice=function() return 120000 end
    R:dispatch(other,other.reply.token.."|pay|1,100")
    assert(not m.drag and not m.pressed)
    m:mouseEvent(125/1380,destination,false,true,1,false)
    assert(other.reply.items and not other.reply.itemsFrom and P.data.items[2].key=="new")
    assert(P.selected[1]==2 and P.order[1]==1 and m.focus=="asset2" and P.amount==1200000)
    -- Only the temporary vehicle reference changes. Replace the row on both clients.
    ref=412
    R:dispatch(other,other.reply.token.."|pay|1,100")
    assert(other.reply.items[2].net==ref and not other.reply.itemsFrom)
    assert(P.data.items[2].net==ref and P.selected[1]==2 and m.focus=="asset2")
    NetworkUtil=network
    farms[1].userIdToPlayer[1].isFarmManager=false
    R:permissionsChanged()
    assert(not R.core.sessions[other] and other.reply.error and other.reply.openId==22)
    farms[1].userIdToPlayer[1].isFarmManager=true
    vehicles[n+1]=nil

    -- The exact payoff action closes a fractional balance in one transaction.
    -- A typed whole amount must never silently change to the full balance.
    for _,debt in ipairs({99983,100017}) do
        data[1]=F.new(0,20000000,debt)
        farms[1].cash=100000
        pad(false) reopen()
        click("loansLink") click("loan1") secondary() typeAmount(1000)
        assert(P.pay==100000 and m.messages[1][2]:find("Use payoff amount",1,true))
        assert((m.primary~=nil)==(debt>100000))
        secondary()
        assert(P.pay==debt and m.primary)
        pad(true) accept()
        assert(m.pad.digits=="1000" and m.pad.value==debt and m.pad:valid())
        primary() primary()
        assert(m.page=="confirm" and P.pay==debt and drawText("Total payment today")=="1000")
        primary()
        assert(#P.data.loans==0 and G:cash(1)==10000000-debt)
    end
    print("PASS: currency rounding, borrowing limits, whole input and exact payoff")
    -- Open a loan, partially prepay, and compare the next payment to the actual bill.
    farms[1].cash=100000
    data[1]=F.new(0,20000000,10000000)
    reopen()
    click("loansLink") click("loan1") secondary() typeAmount(99000)
    assert(m.messages[1][2]:find("1006",1,true))
    assert(#m.messages==2 and m.ui.byId.message and not m.messages[2][3])
    primary() primary()
    local d=P.data
    assert(d.loans[1].principal==100000 and drawText("Scheduled this month")=="1006")
    click("loansLink")
    local listing=false
    for _,r in ipairs(m.ui.draws) do
        if r.text=="1006" then listing=true end
    end
    assert(listing)
    click("loan1")
    assert(drawText("Monthly payment")=="1006" and P.loan.paymentCount==1)
    local copy=C.unpack(C.pack(data[1]))
    local nextbill=-F.advance(copy,copy.month+1,100000000,function()return 0 end,noop)
    assert(nextbill==100583 and #copy.loans==0)
    -- Compare settings and a cash transfer made while the player reviews the transaction.
    farms[1].cash=100000
    reopen()
    primary() typeAmount(5000) secondary() accept() primary() primary()
    assert(m.page=="offer" and drawText("Cash after loan")=="105000")
    farms[1].cash=farms[1].cash-50000
    primary()
    assert(m.page=="new" and P.data.cash==5000000 and #P.data.loans==1)
    primary() primary()
    assert(P.data.cash==5500000 and #P.data.loans==2)
    -- A payment after an unrelated expense.
    reopen()
    click("loansLink") click("loan2") secondary() typeAmount(1000) primary()
    assert(m.page=="confirm" and drawText("Cash after payment")=="54000")
    farms[1].cash=farms[1].cash-20000
    primary()
    assert(m.page=="payment" and P.data.cash==3500000 and P.pay==100000)
    primary() primary()
    assert(P.data.cash==3400000)

    farms[1].cash=cash
    data[1]=C.unpack(C.pack(saved))
    -- Seed an eligible starting loan. Both pieces of equipment cover the balance alone.
    local x=data[1]
    x.loans[1].eligible=true
    tractor.getSellPrice=function()return 160000 end
    vehicle("second",1).getSellPrice=function()return 165000 end
    pad(true) reopen()
    click("loansLink") click("loan1") primary() secondary()
    click("asset1") click("asset2") primary()
    primary()
    assert(m.page=="offer")
    assert(m.modal and #m.ui.fields==3 and m.focus=="back")
    menuFixture:checkDialog(m,146,95,1088,526)
    assert(m.msg==1 and m.messages[1][1]=="Credit score" and m.ui.byId.message)
    local seq=R.core.sequence
    cmd("AXIS_UP_DOWN",1,true)
    assert(m.focus=="message")
    cmd("AXIS_LEFT_RIGHT",1,false)
    assert(m.msg==2 and m.messages[m.msg][1]=="Excess collateral")
    cmd("AXIS_LEFT_RIGHT",1,false)
    assert(#m.messages==3 and m.msg==3 and m.messages[3]==P.context.refinance)
    cmd("AXIS_LEFT_RIGHT",-1,false)
    cmd("AXIS_UP_DOWN",-1,true)
    assert(m.focus=="back" and m.msg==2 and R.core.sequence==seq)
    local hits=0
    for _,r in ipairs(m.ui.draws) do
        if r.text and r.text:find('The collateral value exceeds the loan by',1,true) then hits=hits+1 end
    end
    -- Confirm that backing out leaves the lender's original terms.
    back()
    assert(hits==1 and P.screen=="new" and #P.selected==2 and farms[1].cash==cash and data[1].loans[1].eligible)
    -- A changed cash balance during refinancing requires a new confirmation.
    primary()
    assert(m.page=="offer")
    farms[1].cash=1
    primary()
    assert(P.screen=="new" and P.data.reviewAgain and not m.primary)
    assert(#m.messages==3 and m.messages[1][2]==P.text.fee and m.messages[1][3]==true)
    assert(m.ui.byId.message and m.messages[2][1]=="Net Loan Cost" and m.messages[3]==P.context.term)
    assert(#P.selected==2 and farms[1].cash==1 and data[1].loans[1].eligible)
    m:onFrameClose()
    menuFixture.open,menuFixture.gamepad=false,false
    farms[1].cash,tractor.getSellPrice,data[1]=cash,price,saved
    for i=#vehicles,n+1,-1 do vehicles[i]=nil end
    print("PASS: loan review, payment previews, cash changes, shared inventory, draft retention and access")
end
