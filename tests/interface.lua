-- Use a separate client view. These local changes must not send a request.
return function(m,input,click,draw)
    local P,C=LFSOPanel,LFSOControls.colors
    local original,seq=P.data,LFSORuntime.core.sequence
    local function command(key,value)
        for _,r in ipairs(m.ui.draws) do
            if r[key]==value then return r end
        end
        error("Missing "..key.." "..tostring(value))
    end
    local function checkLimit(size)
        for i,r in ipairs(m.ui.draws) do
            if r.text==(m.page=="collateral" and "Collateral value" or "Max Available Loan") then
                local value=m.ui.draws[i+1]
                assert(value.size==size and value.align=="right")
                assert(value.y+value.size/2==r.y+r.size/2)
                return
            end
        end
        error("Missing loan limit")
    end
    local function checkPanels()
        local panels={}
        for _,r in ipairs(m.ui.draws) do
            if r.mask and r.color==C.tile and r.y==178 then panels[#panels+1]=r end
        end
        assert(#panels==2)
        local left,right=panels[1],panels[2]
        assert(left.w==right.w and left.h==right.h and right.x-left.x-left.w==14)
        assert(left.y+left.h==(m.page=="detail" and 555 or 645))
    end
    local d={farm=original.farm,token=original.token,openId=original.openId,month=1,
        score=800,loans={},items={},cash=10000000}
    P:receive(d)
    assert(#m.messages==1 and m.messages[1]==P.context.home and not m.ui.byId.message)
    d.message="Payment recorded"
    m:refresh()
    assert(#m.messages==2 and m.messages[1][2]=="Payment recorded" and m.messages[2]==P.context.home)
    assert(m.ui.byId.message and command("text","1 / 2"))
    m.focus="message"
    input("AXIS_LEFT_RIGHT",1)
    assert(m.msg==2 and command("text","2 / 2") and command("text",P.context.home[2]))
    input("AXIS_LEFT_RIGHT",1)
    assert(m.msg==1 and command("text","Payment recorded"))
    d.message=nil
    m:refresh()
    click("equipmentLink")
    assert(command("text","Highest rating") and command("text","No eligible equipment"))
    assert(not m.ui.byId.asset1 and not m.ui.photos)
    input("BACK")
    click("loansLink")
    assert(m.focus=="tab2" and not m.ui.byId.loan1 and #m.messages==1 and not m.ui.byId.message)
    input("BACK") input("CANCEL") input("ACTIVATE")
    assert(m.page=="collateral" and not m.primary and #m.messages==1 and m.messages[1]==P.context.collateral and command("text","No eligible equipment"))
    checkLimit(19)
    input("BACK") input("BACK")
    local name="Large tractor with heavy duty front loader"
    d.items[1]={key="one",name=name,value=5000000,lock=0}
    P:receive(d)
    input("CANCEL")
    checkPanels()
    local amount=command("id","amount")
    for _,id in ipairs({"amount","term","frequency"}) do
        local box,target=command("id",id),m.ui.byId[id]
        assert(box.x==amount.x and box.w==amount.w and box.h==amount.h)
        assert(target.x<box.x and target.x+target.w==box.x+box.w)
        assert(target.framed and target.y==box.y and target.h==box.h)
    end
    assert(command("text","Total repayment").y==command("text","Max Available Loan").y)
    assert(command("text","Max Available Loan").color==C.amber)
    assert(#m.messages==2 and m.messages[1][2]==P.text.select and m.ui.byId.message)
    assert(m.messages[2]==P.context.new)
    m.focus="term"
    m:refresh()
    assert(#m.messages==2 and m.messages[2]==P.context.term)
    m.focus="message"
    input("AXIS_LEFT_RIGHT",1)
    assert(m.msg==2 and m.messages[2]==P.context.term and command("icon","info"))
    m.focus="amount"
    m:refresh()
    checkLimit(19)
    input("ACTIVATE")
    local last=command("text","Collateral summary").y
    for _,title in ipairs({"Credit score","Items selected","Total resale value","Calculation","Collateral value","Loan amount"}) do
        local nextY=command("text",title).y
        assert(nextY>last and nextY<645,title)
        last=nextY
    end
    local amountCount=0
    for _,r in ipairs(m.ui.draws) do
        if r.text and r.text:find("Loan amount",1,true) then amountCount=amountCount+1 end
    end
    assert(amountCount==1)
    local label=command("text",name)
    assert(label.first.." "..label.second==name and label.ty2<label.ty)
    local measure=getTextWidth
    getTextWidth=function() error("Idle image row measured its label again") end
    draw()
    getTextWidth=measure
    input("ACCEPT") input("CANCEL")
    checkLimit(23)
    assert(m.primary and #m.messages==1 and not m.ui.byId.message)
    checkPanels()
    input("BACK")
    P:receive(original)
    click("loansLink")
    assert(#m.messages==1 and m.messages[1]==P.context.loans and m.ui.byId.loan1)
    click("loan1")
    checkPanels()
    assert(#P.loan.items<=1 and not m.ui.byId.order)
    assert(command("text","Collateral").y>555)
    input("ACTIVATE")
    checkPanels()
    assert(command("text","Total payment today").y==command("text","Interest saved").y)
    input("BACK") input("BACK") input("BACK")
    assert(m.page=="home" and LFSORuntime.core.sequence==seq)
    print("PASS: shared forms, input bounds, aligned totals, empty states and cached two-line names")
end
