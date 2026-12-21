-- Use a fixed clock and character width. The selected message must stay
-- independent of the two-line display interval.
return function(m)
    local C=LFSOControls
    local oldTime,measure,render=g_time,getTextWidth,renderText
    local count,owner=0,{}
    local area={absPosition={0,0},absSize={1,1},aspect=1380/760}
    local seq=LFSORuntime.core.sequence
    local u,labels,positions
    function getTextWidth(size,text)
        count=count+1
        return utf8.len(text)*10/1380
    end
    function renderText(x,y,size,text)
        assert(utf8.len(text)<=10 and math.abs(size*760-18)<.001)
        labels[#labels+1]=text
        positions[#positions+1]=y*760
    end
    local function view(text)
        u=C.new()
        u:noticeText(0,100,100,text,owner)
        u:alignNotice(1,100)
        assert(u.draws[1].h+8==C.noticeHeight and C.noticeHeight==56)
    end
    local function show(time,first,second)
        labels,positions,g_time={},{},time
        u:draw(area)
        assert(labels[1]==first and labels[2]==second and #labels<=2)
        -- FS25 bitmap text extends about 80% of its size above the baseline.
        local mid=(positions[1]+positions[#positions])/2+18*.4
        assert(math.abs(mid-(760-128))<.001)
    end
    g_time=100
    local message="First line Next line Third line Last line End"
    view(message)
    show(100,"First line","Next line")
    local measured=count
    show(6099,"First line","Next line")
    show(6100,"Third line","Last line")
    show(12100,"End")
    show(18100,"First line","Next line")
    assert(count==measured)
    show(24100,"Third line","Last line")
    view(message)
    show(24200,"Third line","Last line")
    view("New notice")
    show(24200,"New notice")
    show(31000,"New notice")
    view("One line\nNext line")
    show(31000,"One line","Next line")
    show(38000,"One line","Next line")
    view(string.rep("é",22))
    show(38000,string.rep("é",10),string.rep("é",10))
    show(44000,"éé")
    -- Compare the actual rectangle heights for the same viewport. The
    -- page, dialog and field shortcut each use a different transform.
    local fill=drawFilledRect
    local heights,center,iconCenter,firstLine={}
    local texture={setUVs=function()end,setColor=function()end}
    function texture:setPosition(x,y) self.y=y end
    function texture:setDimension(w,h) self.h=h end
    function texture:render()
        iconCenter=self.y+self.h/2
        assert(math.abs(iconCenter-center)<1e-8)
    end
    local art={overlay=texture,uv={}}
    function drawFilledRect(x,y,w,h,r,g,b,a)
        if r==C.colors.info[1] then
            heights[#heights+1]=h
            center=y+h/2
        end
    end
    function renderText(x,y,size,text)
        local mid=y+size*.4
        if text=="First" then firstLine=mid return end
        if text=="Second" then
            mid=(mid+firstLine)/2
            firstLine=nil
        end
        assert(math.abs(mid-iconCenter)<1e-8,text.." is off center")
    end
    for _,ratio in ipairs({16/9,16/10,3440/1440}) do
        local page={absPosition={.07,0},absSize={.93,1},aspect=ratio}
        local scale=math.min(.93*ratio/1380,1/760)
        local field={absPosition={.1,.11},absSize={.8,.78},aspect=ratio,noticeScale=scale}
        local function bar(ui,y)
            local first=#ui.draws+1
            ui:box(0,y,1048,C.noticeHeight,C.colors.info)
            ui:icon("warning",18,y+16,24)
            ui:line(54,y+19,206,"Title",18,nil,nil,true)
            ui:noticeText(291,y,520,y==104 and "Current" or "First\nSecond")
            ui:line(880,y+19,90,"1 / 2",18,nil,"center",true)
            ui:alignNotice(first,y)
        end
        local main=C.new()
        bar(main,104)
        bar(main,657)
        main:draw(page,nil,nil,art)
        local modal=C.new()
        modal:beginModal(nil,146,95,1088,526)
        bar(modal,169)
        modal:draw(page,nil,nil,art)
        local shortcut=C.new()
        bar(shortcut,640)
        shortcut:draw(field,nil,nil,art)
        assert(#heights==4)
        for _,height in ipairs(heights) do assert(math.abs(height/scale-56)<.001) end
        heights={}
    end
    drawFilledRect=fill
    assert(LFSORuntime.core.sequence==seq)
    g_time,getTextWidth,renderText=oldTime,measure,render
    print("PASS: centered notifications, timed overflow, UTF-8, stable focus and cached measurements")
end
