-- Feed synthetic screen-space button dimensions to the LFSO renderer.
-- Check actual draw calls, including a UI scale change at fixed resolution.
return function(fixture,m)
    local menu,C=g_inGameMenu,LFSOControls
    local original,text,width=menu.menuButton,renderText,getTextWidth
    local prior=menu.buttonsPanel
    menu.buttonsPanel={absSize={1,42/760}}
    local atlas=fixture.images["gui/menu.dds"]
    local render=atlas.render
    local calls,labels,icons=0,{},{}
    local function near(a,b) assert(math.abs(a-b)<1e-7,a.." != "..b) end
    function getTextWidth(size,s)
        calls=calls+1
        return width(size,s)
    end
    function renderText(x,y,size,s) labels[s]={size=size,bold=fixture.bold} end
    function atlas:render()
        icons[#icons+1]={self.x,self.y,self.w,self.h}
        render(self)
    end
    local u=C.new()
    u.prompts={gamepad=true}
    u:prompt("both","Q / E","Change tab")
    u:prompt("B","Esc","Back","back")
    local row=u.prompts
    local area={absPosition={.07,0},absSize={.93,1}}
    local function draw()
        labels,icons={},{}
        u:draw(area,nil,nil,m.art)
        near(row[#row].x+row[#row].width,1-.93*12/1380)
        assert(u:actionAt(row[2].x+row[2].width/2,row.center)==row[2])
        assert(not fixture.bold)
    end
    for _,size in ipairs({{1280,720},{1280,800},{1920,1080},{2048,1152},{3440,1440},{3840,2160}}) do
        local w,h=table.unpack(size)
        area.aspect=w/h
        local b={iconSize={},keyGlyphSize={0,0},keyOverlay={textSizeFactor=.55}}
        menu.menuButton={b}
        for _,scale in ipairs({.8,1,1.25}) do
            b.textSize,b.textBold=16*scale/h,scale~=1
            b.iconSize[1],b.iconSize[2]=22*scale/w,22*scale/h
            b.keyGlyphSize[2]=24*scale/h
            b.isKeyboardMode=true -- A hidden button can retain its old input mode.
            draw()
            assert(#icons==3 and labels.BACK.bold==b.textBold)
            near(labels.BACK.size,b.textSize)
            for i,r in ipairs(icons) do
                local factor=i==3 and .72 or 1
                near(r[3],b.iconSize[1]*factor)
                near(r[4],b.iconSize[2]*factor)
                near(r[2]+r[4]/2,row.center)
            end
            near(icons[2][1]-icons[1][1],b.iconSize[1]+4*row.dx+width(b.textSize,"/"))
            local prior=calls
            draw()
            assert(calls==prior)
        end
        b.textBold=false
        b.isKeyboardMode=false
        u.prompts.gamepad=false
        draw()
        assert(#icons==0 and labels.Esc.bold and not labels.BACK.bold)
        near(labels.Esc.size,b.keyGlyphSize[2]*b.keyOverlay.textSizeFactor)
        b.keyGlyphSize[2]=18/h
        draw()
        near(labels.Esc.size,18/h*.55)
        b.keyOverlay=nil
        draw()
        near(labels.Esc.size,b.textSize)
        u.prompts.gamepad=true
        b.iconSize={0,0}
        draw()
        near(icons[1][4],30/1080)
        menu.menuButton=nil
        draw()
        near(labels.BACK.size,16/1080)
    end
    -- Check reference dimensions and a panel-only resize.
    area.aspect=2048/1152
    menu.buttonsPanel={absSize={1,42/1152}}
    menu.menuButton={{textSize=16/1080,iconSize={32/2048,32/1152}}}
    draw()
    assert(labels["CHANGE TAB"] and labels["/"] and not labels.Back)
    near(row.center*1152,21)
    near(icons[3][4]*1152,23.04)
    menu.buttonsPanel.absSize[2]=38/1152
    draw()
    near(row.center*1152,19)
    menu.buttonsPanel=prior
    -- A crowded row uses its available spacing before any size reduction.
    area.aspect=16/9
    menu.menuButton={{textSize=.021,iconSize={.012,.012*area.aspect}}}
    for i=3,8 do u:prompt("A","Enter","Action "..i) end
    draw()
    near(labels.BACK.size,.021)
    assert(row.gap<26*row.dx)
    menu.menuButton[1].textSize=.036
    draw()
    assert(labels.BACK.size<.036 and row[1].x>=area.absPosition[1])
    near(labels.BACK.size/.036,icons[1][3]/.012)
    menu.menuButton,renderText,getTextWidth,atlas.render=original,text,width,render
    print("PASS: menu text, key and icon sizes, UI scale changes, cache, fallback and crowded rows")
end
