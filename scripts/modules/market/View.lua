-- Retain one page of cards. Sorting and navigation use the local snapshot.
LFSOMarketView={}
local V,C,M=LFSOMarketView,LFSOControls.colors,LFSOMarket
local F=LFSOFinance
local min,max,floor=math.min,math.max,math.floor
local function money(v) return LFSOPanel.money(v*100) end
local function hours(t) return t and string.format("%.1f h",t/10) or "—" end
local function age(months) return months==0 and "Under 1 month" or LFSOPanel.duration(months) end
local dates={"January","February","March","April","May","June","July","August","September","October","November","December"}
local sorts={"Lowest price","Highest price","Fewest hours","Newest","Biggest discount"}
local rank={
    function(r) return r.price end,function(r) return -r.price end,
    function(r) return r.hours end,function(r) return -r.id end,function(r) return r.percent end
}
local function optionList(set,label)
    local list={}
    for key,name in pairs(set) do list[#list+1]={key=key,title=name} end
    table.sort(list,function(a,b) return a.title<b.title or (a.title==b.title and a.key<b.key) end)
    table.insert(list,1,{title=label})
    return list
end
local function find(list,key)
    for i,v in ipairs(list) do if v.key==key then return i end end
    return 1
end
function V.select(m,i)
    m.index=max(1,min(i,#m.filtered))
    local first=m.first or 1
    if m.index<first then first=m.index-(m.index-1)%3 end
    if m.index>=first+6 then first=m.index-(m.index-1)%3-3 end
    m.first=max(1,min(first,1+3*max(0,math.ceil(#m.filtered/3)-2)))
end
local columns=6
V.visibleRows=3
function V.locate(m,row,column)
    local rows=m.categoryRows
    m.row=max(1,min(row,#rows))
    local line=rows[m.row]
    m.column=line and max(1,min(column,#line.items)) or 1
    m.top=max(1,min(m.top,m.row,max(1,#rows-V.visibleRows+1)))
    if m.row>=m.top+V.visibleRows then m.top=m.row-V.visibleRows+1 end
end
function V.categories(m,catalog,frame)
    local old=m.categoryRows and m.categoryRows[m.row]
    local selected=old and old.items[m.column].name
    local rows={}
    local row,column=1,1
    for _,section in ipairs(LFSOCatalog.sections(catalog,g_storeManager,frame)) do
        for i,cat in ipairs(section.items) do
            if (i-1)%columns==0 then
                rows[#rows+1]={title=section.title,first=i==1,items={}}
            end
            local items=rows[#rows].items
            items[#items+1]=cat
            if cat.name==selected then row,column=#rows,#items end
        end
    end
    m.categoryRows,m.catalog=rows,catalog
    V.locate(m,row,column)
    if m.category and not catalog.groups[m.category] then
        m.category,m.brand,m.focus,m.msg=nil,nil,"grid",1
    end
end

-- Build the category lookup only when a new server snapshot arrives.
function V.inventory(m,rows)
    m.byCategory,m.offers={},{}
    for _,r in ipairs(rows) do
        local list=m.offers
        if not r.offer then
            list=m.byCategory[r.category]
            if not list then
                list={}
                m.byCategory[r.category]=list
            end
        end
        list[#list+1]=r
    end
end

function V.filter(m,id)
    local brands={}
    local items=m.offer and m.offers or m.byCategory[m.category] or {}
    for _,r in ipairs(items) do brands[r.model.make]=r.model.make end
    m.brands=optionList(brands,"All brands")
    if not brands[m.brand] then m.brand=nil end
    m.filtered={}
    for _,r in ipairs(items) do
        if not m.brand or m.brand==r.model.make then m.filtered[#m.filtered+1]=r end
    end
    local key=rank[m.sort]
    table.sort(m.filtered,function(a,b)
        local a1,b1=key(m.previews[a] or a),key(m.previews[b] or b)
        return a1<b1 or (a1==b1 and a.id<b.id)
    end)
    m.first=1
    if id then
        for i,r in ipairs(m.filtered) do if r.id==id then V.select(m,i) return end end
    end
    V.select(m,1)
    m.modal=nil
end
function V.change(m,field,step)
    if field=="sort" then m.sort=(m.sort-1+step)%#sorts+1
    else
        local list=m.brands
        local n=find(list,m[field])
        m[field]=list[(n-1+step)%#list+1].key
    end
    V.filter(m)
end
local function right(u,x,y,w,v,size,c,bold)
    u:line(x,y,w,v,size,c,"right",bold~=false)
end
local function header(m,u)
    u:box(0,0,1380,760,C.bg)
    u:box(0,0,1380,61,C.header)
    u:line(24,13,740,"LFSO   /   Equipment market",27,C.white,nil,true)
    if m.year then right(u,764,17,205,dates[m.period].." / Year "..m.year,19,C.muted,false) end
    u:box(993,13,1,34,C.edge)
    u:line(1017,17,151,"Available cash",19,C.muted)
    right(u,1171,15,187,m.balance and LFSOPanel.money(m.balance) or "—",22,C.mint)
    u:box(0,60,1380,1,C.edge)
    for i,name in ipairs({"Used equipment","New equipment offers"}) do
        local x,w=i==1 and 20 or 218,i==1 and 178 or 252
        local selected=m.offer==(i==2)
        u:line(x,75,w,name,20,selected and C.mint or C.muted,"center",true)
        if selected then u:box(x,106,w,3,C.mint) end
        u:field("tab"..i,x,63,w,48)
    end
    local n=#m.filtered
    local text=n>0 and (m.first.."–"..min(n,m.first+5).." of "..n..(n==1 and " listing" or " listings")) or "0 listings"
    if V.browsing(m) then
        local count=m.catalog and #m.catalog.order
        text=count and (count..(count==1 and " category" or " categories")) or ""
    elseif m.category then
        u:line(505,75,445,m.catalog.groups[m.category].title,20,C.white,nil,true)
    end
    right(u,960,76,397,text,17,C.muted,false)
end
local function selector(m,u,id,label,title,x,w,lw)
    u:line(x,147,lw-8,label,17,C.muted)
    x,w=x+lw,w-lw
    u:surface(x,138,w,41,C.input,C.edge,id)
    u:icon("left",x+8,149,18,C.mint)
    u:icon("right",x+w-26,149,18,C.mint)
    u:line(x+27,148,w-54,title,17,C.white,"center",true)
    u:field(id,x,138,w,41,nil,function(step) V.change(m,id,step) end).framed=true
end
local function grid(m,u)
    u:surface(20,123,845,523,C.tile,C.border)
    selector(m,u,"brand","Brand",m.brands[find(m.brands,m.brand)].title,34,395,70)
    selector(m,u,"sort","Sort by",sorts[m.sort],451,393,79)
    for k=0,5 do
        local i=m.first+k
        local r=m.filtered[i]
        if not r then break end
        local original=r
        r=m.previews[r] or r
        local x,y=34+k%3*270,191+floor(k/3)*224
        local selected=m.index==i
        local id="lot"..i
        u:surface(x,y,259,213,selected and C.active or C.inset,selected and C.mint or C.edge,id)
        local photo=u:equipment(x+4,y+60,r,selected and C.selected or C.frame,false,251,112)
        photo.image=m.photos[original]
        u:line(x+12,y+121,158,r.model.make,16,selected and C.mint or C.muted)
        right(u,x+171,y+121,76,r.offer and "New" or hours(r.hours),16,C.muted,false)
        u:line(x+12,y+143,235,r.model.name,19,C.white,nil,true)
        u:box(x+12,y+171,235,1,C.border)
        local badge=r.deal==2 and "Low rate" or string.format("%+d%%",r.percent)
        u:line(x+12,y+179,77,badge,18,r.percent>0 and C.amber or C.mint,nil,true)
        right(u,x+90,y+179,157,money(r.price),19,selected and C.mint or C.white)
        local field=u:field(id,x,y,259,213)
        field.index,field.framed=i,true
    end
    local n=#m.filtered
    if n>6 then
        local h=max(29,437*6/n)
        u:box(846,191,5,437,C.inset)
        u:box(846,191+(437-h)*(m.first-1)/(3*(math.ceil(n/3)-2)),5,h,C.mint)
        u:field("track",840,191,17,437)
    elseif n==0 then
        u:line(48,387,785,m.ready and "No listings available." or "Loading equipment…",21,C.muted,"center")
    end
end
local function pair(u,y,label,value,ink)
    u:line(901,y,199,label,18,C.muted)
    right(u,1107,y,231,value,19,ink or C.white)
end
local function details(m,u,r)
    local x=901
    u:surface(881,123,479,215,C.tile,C.border)
    if not r then return end
    local category=r.category or m.category or r.model.item.categoryName
    u:line(x,141,285,r.model.full,21,C.white,nil,true)
    right(u,x+291,143,146,r.model.categories[category] or "Equipment",16,C.muted,false)
    if r.offer then
        local plan=F.deals[r.deal]
        local q=F.offerTerms(r.base,r.deal,m.score)
        pair(u,185,"New price",money(r.base))
        if plan.reduction>0 then
            pair(u,220,"Rate reduction","2 percentage points",C.mint)
        else
            pair(u,220,"Discount",money(r.base-r.price).."  ("..plan.discount.."%)",C.mint)
        end
        pair(u,255,"Offer price",money(r.price),C.mint)
        pair(u,293,"Offer ends",r.remaining==1 and "End of this month" or "End of next month")
        u:surface(881,352,479,294,C.tile,C.border)
        u:line(x,366,259,plan.title,20,C.white,nil,true)
        right(u,x+263,368,174,"Financing required",16,C.amber)
        u:box(x,397,437,1,C.border)
        pair(u,406,"Down payment",plan.down.."%   "..LFSOPanel.money(q.deposit),
            m.balance and q.deposit>m.balance and C.red or C.white)
        pair(u,439,"Loan amount",LFSOPanel.money(q.amount))
        pair(u,472,"Loan term",LFSOPanel.duration(q.term))
        if q.rate then
            u:line(x,505,194,"Annual interest rate",18,C.muted)
            right(u,1103,505,119,m.score.." / 850",18,C.white)
            u:icon("arrow",1233,503,24,C.muted)
            right(u,1267,505,71,q.rate.."%",19,C.mint)
        else
            pair(u,505,"Annual interest rate",plan.reduction>0 and "Standard less 2 points" or "Standard rate",C.mint)
        end
        pair(u,538,"Monthly payment",q.payment and LFSOPanel.money(q.payment) or "—",C.mint)
        pair(u,571,"Total interest",q.totalInterest and LFSOPanel.money(q.totalInterest) or "—")
        pair(u,604,"Early repayment fee",q.discount>0 and "Up to "..LFSOPanel.money(q.discount) or "None",
            q.discount>0 and C.amber or C.white)
        return
    end
    u:surface(x,180,437,73,C.inset)
    u:line(x+14,188,178,"Operating hours",16,C.muted)
    u:line(x+14,213,178,hours(r.hours),22,C.white,nil,true)
    u:box(x+183,191,1,50,C.edge)
    u:line(x+204,188,215,"Age",16,C.muted)
    u:line(x+204,213,215,age(r.age),21,C.white,nil,true)
    u:line(x,266,437,"Reported issues",19,C.white,nil,true)
    u:line(x,298,437,M.issues[r.issue],17,r.issue==1 and C.muted or C.amber)
    u:surface(881,351,479,163,C.tile,C.border)
    u:line(x,366,214,"Service history",20,C.white,nil,true)
    right(u,x+215,369,222,M.status[r.docs],17,C.muted,false)
    u:surface(x,403,437,31,C.inset)
    for i,name in ipairs({"Work","Maintenance","Repairs"}) do
        local y=409+(i-1)*34
        u:line(x+10,y,174,name,16,i==1 and C.muted or C.white,nil,i==1)
        right(u,x+190,y,74,i==1 and "Entries" or r.counts[i-1],16,i==1 and C.muted or C.white)
        right(u,x+273,y,154,i==1 and "Last entry" or hours(r.last[i-1]),16,i==1 and C.muted or C.white)
    end
    u:surface(881,527,479,119,C.tile,C.border)
    u:line(x,539,340,"Seller’s note",20,C.white,nil,true)
    u:paragraph(x,564,437,74,"“"..M.sellerNote(r).."”",18,C.white)
end

local function dialog(m,u,r)
    local records=m.modal=="records"
    local n=records and #r.records or #r.model.keys
    local first=m.offset
    local editable=r.offer and not F.deals[r.deal].fixed and #r.model.keys>0
    u:beginModal(u.draws,148,95,1084,548)
    u:surface(148,95,1084,548,C.bg,C.edge)
    u:box(150,97,1080,59,C.header)
    u:line(171,111,818,(records and "Service records" or "Equipment configuration").."   /   "..r.model.full,24,C.white,nil,true)
    right(u,995,115,211,n==0 and "Standard" or first.."–"..min(n,first+4).." of "..n,17,C.muted,false)
    u:surface(170,169,1040,83,C.tile,C.border)
    local summary=records and {{"Operating hours",hours(r.hours)},{"Age",age(r.age)},{"Record status",M.status[r.docs]}}
        or {{"New price",money(r.base)},{"Listed price",money(r.price)},{r.deal==2 and "Rate reduction" or "Price difference",r.deal==2 and "2 percentage points" or string.format("%+d%%",r.percent)}}
    for i,v in ipairs(summary) do
        local a=194+(i-1)*345
        if i>1 then u:box(a-24,181,1,59,C.edge) end
        u:line(a,180,299,v[1],17,C.muted)
        u:line(a,211,299,v[2],22,not records and i==3 and (r.percent>0 and C.amber or C.mint) or C.white,nil,true)
    end
    u:surface(170,267,1040,40,C.inset)
    local function row(y,values,bold)
        local starts=records and {190,377,547,758,1180} or {190,595,1180}
        for i,v in ipairs(values) do
            u:line(starts[i],y,starts[i+1]-starts[i]-17,v,17,bold and C.muted or C.white,
                records and i==1 and "right" or nil,bold)
        end
    end
    row(277,records and {"Hours at service","Type","System","Work completed"} or {"Option","Installed configuration"},true)
    for i=first,min(n,first+4) do
        local y=320+47*(i-first)
        if records then
            local entry=r.records[i]
            local work=M.work[entry[2]]
            row(y,{hours(entry[1]),work[1],work[2],work[3]})
        else
            local key=r.model.keys[i]
            local option=r.model.item.configurations[key][r.options[key]]
            local title=key:gsub("(%l)(%u)","%1 %2"):gsub("^%l",string.upper)
            local value=option and option.name or "Standard"
            if editable then
                local changes=LFSOCatalog.choice(r.model,r.options,key,1)
                local selected=i==m.option
                u:surface(586,y-6,594,36,selected and C.focus or C.inset,selected and C.lime or C.edge)
                u:line(190,y,384,title,17,C.white)
                u:line(621,y,524,value,17,changes and C.white or C.muted,"center")
                if changes then
                    u:icon("left",597,y,18,C.mint)
                    u:icon("right",1150,y,18,C.mint)
                    u:field("option"..i,586,y-6,594,36).option=i
                end
            else row(y,{title,value}) end
        end
        if i<min(n,first+4) then u:box(182,y+34,990,1,C.border) end
    end
    if n==0 then u:line(190,395,995,"Standard equipment",20,C.muted,"center") end
    if n>5 then
        u:box(1201,311,5,228,C.inset)
        u:box(1201,311+228*(first-1)/n,5,228*5/n,C.mint)
        u:field("track",1194,311,18,228)
    end
    m.messages=records and {{"Service records","A missing entry does not necessarily mean the owner missed a service."}}
        or editable and {{"Configuration","Available factory options change the offer price. The financing terms are fixed."}}
        or {{"Configuration","This listing has a fixed configuration."}}
    u:messageBar(m,170,562,1040)
    u.prompts={gamepad=m.gamepad}
    if editable then
        u:prompt("vertical","↑ / ↓","Choose option")
        u:prompt("horizontal","← / →","Change value")
    elseif n>5 then u:prompt("vertical","↑ / ↓","Scroll list") end
    u:prompt("B","Esc","Back","back")
end

function V.browsing(m)
    return not m.offer and not m.category
end
function V.cardId(row,column)
    return "category"..row.."_"..column
end
local function categoryGrid(m,u)
    local rows=m.categoryRows
    local n=#rows
    local y,last=123,min(n,m.top+V.visibleRows-1)
    local headers=1
    for i=m.top+1,last do
        if rows[i].first then headers=headers+1 end
    end
    local height=floor((519-headers*30-2*11)/V.visibleRows)
    for i=m.top,last do
        local row=rows[i]
        if row.first or i==m.top then
            u:line(21,y,1300,row.title,20,C.white,nil,true)
            y=y+30
        end
        for j,cat in ipairs(row.items) do
            local x=20+(j-1)*222
            local selected=i==m.row and j==m.column
            local count=m.byCategory[cat.name] and #m.byCategory[cat.name] or 0
            local empty=count==0
            local id=V.cardId(i,j)
            u:surface(x,y,211,height,empty and C.inset or selected and C.active or C.tile,empty and C.border or C.edge,id)
            local photo=u:equipment(x+5,y+(height-30)/2,cat,selected and C.selected or C.frame,false,201,height-40)
            photo.image=m.photos[cat]
            if empty then u:box(x+4,y+4,203,height-38,C.black) end
            u:line(x+10,y+height-29,153,cat.title,16,empty and C.muted or C.white,nil,true)
            right(u,x+165,y+height-30,36,count,18,empty and C.muted or C.mint)
            local f=u:field(id,x,y,211,height)
            f.row,f.column,f.framed=i,j,true
        end
        y=y+height+11
    end
    if n>V.visibleRows then
        u:box(1353,123,5,514,C.inset)
        u:box(1353,123+514*(m.top-1)/n,5,514*V.visibleRows/n,C.mint)
        u:field("track",1346,123,17,514)
    elseif n==0 then
        u:line(20,375,1340,m.ready and "No categories available." or "Loading equipment…",21,C.muted,"center")
    end
    m.messages={{"Used equipment","Select a category to compare used equipment."}}
    if m.error then table.insert(m.messages,1,{"Market unavailable",m.error,"warning"}) end
    u:messageBar(m,20,657,1340)
    u.prompts={gamepad=m.gamepad}
    if m.error then
        u:prompt("horizontal","← / →","Change message")
    elseif n>0 then
        u:prompt("L","Tab","Change group")
        u:prompt("D","Arrows","Choose category")
    end
    u:prompt("both","Q / E","Change tab","page")
    if n>0 then
        local key=rows[m.row].items[m.column].name
        local enabled=m.byCategory[key]~=nil
        u:prompt("A","Enter","Open category",enabled and "press" or nil,not enabled)
    end
    u:prompt("B","Esc","Back","back")
end

function V.build(m)
    local u=LFSOControls.new()
    header(m,u)
    if V.browsing(m) then categoryGrid(m,u) return u end
    grid(m,u)
    local r=m.filtered[m.index]
    r=m.previews[r] or r
    details(m,u,r)
    if r and m.modal then dialog(m,u,r) return u end
    local terms=r and r.deal==2 and "The reduced rate requires a 30% down payment. No early repayment fee applies."
        or "Repaying 25% of the original principal early costs 25% of the discount. This also applies to refinancing."
    m.messages=m.offer and {{"Financing terms",terms},
        {"New equipment offers","Preview only. Financing terms are fixed. Offers change at month-end."}} or {
        {"Used equipment","Price and appearance do not always reflect equipment condition. A good price can hide costly repairs. Some faults may only become apparent during operation."},
        {"Service records","A missing entry does not necessarily mean the owner missed a service."}}
    if m.error then table.insert(m.messages,1,{"Market unavailable",m.error,"warning"}) end
    u:messageBar(m,20,657,1340)
    u.prompts={gamepad=m.gamepad}
    u:prompt("L","Tab","Move focus")
    if m.focus=="grid" then u:prompt("D","Arrows","Choose listing")
    else u:prompt("horizontal","← / →",m.focus=="message" and "Change message" or "Change value") end
    u:prompt("both","Q / E","Change tab","page")
    if not m.offer then
        local off=not r or #r.records==0
        u:prompt("X","Space","Service records",not off and "secondary" or nil,off)
    end
    if r and m.focus=="grid" then u:prompt("A","Enter","View configuration","press") end
    u:prompt("B","Esc","Back","back")
    return u
end
