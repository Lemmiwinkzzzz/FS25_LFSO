-- Use physical pixels for the test inputs. The menu and mouse use normalized coordinates.
return function(fixture,m)
    local menu=g_inGameMenu
    local panel=menu.buttonsPanel
    local atlas=fixture.images["gui/menu.dds"]
    local dial=fixture.images["gui/creditScale.dds"]
    local render,measure=atlas.render,getTextWidth
    local measurements=0
    local function near(a,b) assert(math.abs(a-b)<0.00001,a.." != "..b) end
    function getTextWidth(...)
        measurements=measurements+1
        return measure(...)
    end
    fixture.gamepad=true
    m:refresh()
    g_screenAspectRatio=16/9
    local empty=m:viewport()
    near(empty.absPosition[1]*1920,125)
    near(empty.absPosition[2]*1080,0)
    for _,size in ipairs({{2048,1152,133,42},{1920,1080,125,40},{1280,720,72,25},
            {1280,800,96,41},{3440,1440,168,54},{3840,2160,312,100}}) do
        local width,height,rail,nativeHeight=table.unpack(size)
        g_screenAspectRatio=width/height
        menu.header={absPosition={0,0},absSize={rail/width,1}}
        menu.buttonsPanel={absPosition={0,0},absSize={1,nativeHeight/height}}
        local size,pos=m:getMainElementSize(),m:getMainElementPosition()
        near(width*pos[1],rail)
        near(height*pos[2],0)
        near(width*size[1],width-rail)
        near(height*size[2],height)
        local icons=0
        function atlas:render()
            if self.y+self.h/2<42/760 then
                assert(self.uv[3]==64,"Box around a footer control")
            end
            if self.uv[3]==64 then
                icons=icons+1
                near(self.w*width,self.h*height)
            end
            assert(self.x*width>=rail-.001 and self.y*height>=-.001)
            assert(self.x+self.w<=1.00001 and self.y+self.h<=1.00001)
            render(self)
        end
        m.lfsoBody:draw()
        near(dial.w*width,2*dial.h*height)
        -- Compare the baselines from the actual overview with its bar centers.
        local labels=0
        for _,r in ipairs(m.ui.draws) do
            if r.noticeCenter and r.text then
                local mid=(r.ty+(r.ty2 or r.ty))/2+r.font*.4
                near(mid,1-r.noticeCenter/760)
                labels=labels+1
            end
        end
        assert(labels>=3)
        assert(icons>=5)
        local function checkRow()
            local row=m.ui.prompts
            assert(row.size>0 and row[#row].command=="back")
            near(row.dx*width,row.dy*height)
            near(row.y,0)
            near(row.height*height,nativeHeight)
            near(row.center*height,nativeHeight/2)
            local right=rail/width
            for i,p in ipairs(row) do
                assert(p.x>=right and p.width>0)
                if i>1 then near(p.x-right,26*row.dx) end
                right=p.x+p.width
                if p.command then
                    for _,x in ipairs({p.x-12*row.dx,p.x+p.width/2,right+12*row.dx}) do
                        assert(m.ui:actionAt(x,row.center)==p)
                    end
                end
            end
            near(right*width,width-(width-rail)*12/1380)
            return row
        end
        checkRow()
        local prior=measurements
        m.lfsoBody:draw()
        assert(prior==measurements,"Idle draw repeated font measurements")
        assert(not m:mouseEvent((rail-1)/width,.5,true,false,1,false))
        assert(not m:mouseEvent(.5,-1/height,true,false,1,false))
        local function click(id)
            local f=assert(m.ui.byId[id])
            local x,y=f.x+f.w/2,f.y+f.h/2
            local w,h=(width-rail)/1380,height/760
            if m.ui.modal then w,h=math.min(w,h),math.min(w,h) end
            x=((width+rail)/2+(x-690)*w)/width
            y=(height/2+(380-y)*h)/height
            assert(m:mouseEvent(x,y,true,false,1,false))
            assert(m:mouseEvent(x,y,false,true,1,false))
        end
        click("equipmentLink")
        assert(m.page=="equipment")
        m:handle("back")
        assert(m.page=="home")
        m:handle("primary")
        assert(m.page=="new")
        m:handle("press")
        assert(m.pad and not m.ui.byId.term and not m.ui.byId.amount)
        fixture:checkDialog(m,406,76,568,566)
        click("key8")
        assert(m.pad.digits=="8")
        m.lfsoBody:draw()
        local row=checkRow()
        local cancel=row[#row]
        local x,y=cancel.x+cancel.width/2,row.center
        assert(m:mouseEvent(x,y,true,false,1,false))
        assert(m:mouseEvent(x,y,false,true,1,false))
        assert(not m.pad and m.page=="new")
        m:handle("back")
        assert(m.page=="home")
    end
    atlas.render,getTextWidth=render,measure
    menu.buttonsPanel,menu.header,g_screenAspectRatio=panel,nil,nil
    fixture.gamepad=false
    m:refresh()
    print("PASS: six menu sizes, right-aligned controls, uniform symbols, keypad clicks and font cache")
end
