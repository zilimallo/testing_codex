-- Local rendering only. The host supplies three decoded data files.
return function(config,glyphs,icons,p,seconds,series)
local W,H=1600,1552
local stride=W+1
local pixels=buffer.create(stride*H)
local floor,round,max,min,abs=math.floor,math.round,math.max,math.min,math.abs
local paletteRGB,lookup={},{}
local function color(rgb)
    if lookup[rgb] then return lookup[rgb] end
    local i=#paletteRGB
    assert(i<256,"palette overflow")
    lookup[rgb]=i
    paletteRGB[i+1]=rgb
    return i
end
local function tone(k) return color(tonumber(config.colors[k]:sub(2),16)) end
local bg,card,inner,plot,grid,white,ink,muted,green,slate,gold,blue,red,pink,purple,aqua,orange,teal,dim,black= tone("bg"),tone("card"),tone("inner"),tone("plot"),tone("grid"),tone("white"),tone("ink"),tone("muted"),tone("green"),tone("slate"),tone("gold"),tone("blue"),tone("red"),tone("pink"),tone("purple"),tone("aqua"),tone("orange"),tone("teal"),tone("dim"),tone("black")
local function mix(a,b,t)
    local x,y=paletteRGB[a+1],paletteRGB[b+1]
    local value=0
    for _,base in ipairs({65536,256,1}) do
        value+=round(floor(x/base)%256*(1-t)+floor(y/base)%256*t)*base
    end
    return color(value)
end
local function box(x,y,w,h,c)
    x,y,w,h=round(x),round(y),round(w),round(h)
    if w<1 or h<1 then return end
    assert(x>=0 and y>=0 and x+w<=W and y+h<=H, "bounds "..x..","..y)
    for row=y,y+h-1 do buffer.fill(pixels,row*stride+1+x,c,w) end
end
local function panel(x,y,w,h,r,c)
    box(x,y+r,w,h-2*r,c)
    for i=0,r-1 do
        local pad=round(r-math.sqrt(r*r-(r-i-.5)^2))
        box(x+pad,y+i,w-2*pad,1,c)
        box(x+pad,y+h-1-i,w-2*pad,1,c)
    end
end
local function disk(x,y,r,c)
    for j=-r,r do
        local a=round(math.sqrt(r*r-j*j))
        box(x-a,y+j,a*2+1,1,c)
    end
end
local function line(x,y,u,v,c,width)
    local n=max(abs(u-x),abs(v-y),1)
    for i=0,n do box(x+(u-x)*i/n,y+(v-y)*i/n,width or 1,width or 1,c) end
end
local function len(s,size)
    local w=0
    for i=1,#s do w+=glyphs[tostring(size)][s:byte(i)-31][1] end
    return w
end
local function txt(x,y,s,size,c,align,under)
    s=tostring(s):gsub("[^ -~]","?")
    local w=len(s,size)
    if align=="c" then x-=round(w/2) elseif align=="r" then x-=w end
    local ramp={}
    for a=1,15 do ramp[a]=mix(under or card,c,round(a*7/15)/7) end
    for i=1,#s do
        local g=glyphs[tostring(size)][s:byte(i)-31]
        local step=g[1]+5
        for k=1,#g[2] do
            local ch=g[2]:byte(k)
            if ch~=48 then
                local a=ch>57 and ch-87 or ch-48
                buffer.writeu8(pixels,(y+floor((k-1)/step))*stride+x-1+(k-1)%step,ramp[a])
            end
        end
        x+=g[1]
    end
end
local function star(x,y,r,c)
    for i=-r,r do
        local a=round(r*(1-abs(i)/r)^2)
        box(x-a,y+i,a*2+1,1,c)
    end
end
local function petal(x,y,r,c)
    for j=0,4 do
        local a=j*math.pi*2/5-1.57
        disk(x+round(r*.58*math.cos(a)),y+round(r*.58*math.sin(a)),round(.4*r),c)
    end
    disk(x,y,round(r*.32),gold)
end
local function up(x,y,c)
    for k=0,7 do box(x-floor(k*.65),y+k,2*floor(k*.65)+1,1,c) end
end
local function finish()
    -- PNG chunks with CRC32, stored DEFLATE blocks and Adler32.
    local function be(n) return string.char(floor(n/16777216)%256,floor(n/65536)%256,floor(n/256)%256,n%256) end
    local bxor,rshift,band=bit32.bxor,bit32.rshift,bit32.band
    local crc={}
    for i=0,255 do
        local n=i
        for j=1,8 do n=bxor(rshift(n,1),n%2==1 and 0xedb88320 or 0) end
        crc[i]=n
    end
    local function chunk(kind,data)
        local hash=4294967295
        local function update(s)
            for i=1,#s do
                hash=bxor(rshift(hash,8),crc[band(bxor(hash,string.byte(s,i)),255)])
                if i%131072==0 then task.wait() end
            end
        end
        update(kind)
        update(data)
        return be(#data)..kind..data..be(bit32.bnot(hash))
    end
    local palette={}
    for _,c in ipairs(paletteRGB) do
        table.insert(palette,be(c):sub(2))
    end
    local parts={string.char(120,1)}
    local total=buffer.len(pixels)
    local a,b=1,0
    for start=0,total-1,65535 do
        local len=min(total-start,65535)
        local lo,hi=len%256,floor(len/256)
        table.insert(parts,string.char(start+len==total and 1 or 0,lo,hi,255-lo,255-hi))
        table.insert(parts,buffer.readstring(pixels,start,len))
        for i=start,start+len-1 do
            a+=buffer.readu8(pixels,i)
            b+=a
        end
        a,b=a%65521,b%65521
        if start%131070==0 then task.wait() end
    end
    table.insert(parts,be(b*65536+a))
    return "\137PNG\r\n\26\n"..chunk("IHDR",be(W)..be(H)..string.char(8,3,0,0,0))
        ..chunk("PLTE",table.concat(palette))..chunk("IDAT",table.concat(parts))..chunk("IEND","")
end

local pal={}
for i,rgb in ipairs(icons.palette) do pal[i+34]=color(rgb) end
local function icon(group,key,x,y,sz)
    local id=icons.groups[group][key]
    local img=icons.images[id]
    if not img then star(x,y,9,gold) return end
    local side=icons.size
    local left,top=x-floor(sz/2),y-floor(sz/2)
    for j=0,sz-1 do
        local row=floor((j+.5)*side/sz)*side
        for i=0,sz-1 do
            local index=pal[img:byte(row+1+floor((i+.5)*side/sz))]
            if index then buffer.writeu8(pixels,(top+j)*stride+1+left+i,index) end
        end
    end
end
local function fmt(n)
    if not n then return "-" end
    local unit=1
    while abs(n)>=1000 and unit<7 do n/=1000 unit+=1 end
    if unit==1 then return tostring(round(n)) end
    return string.format(abs(n)>=100 and "%.1f %s" or "%.2f %s",n,({"","K","M","B","T","Q","Qt"})[unit])
end
local function duration(n)
    n=max(0,floor(n))
    return string.format("%02d:%02d:%02d",floor(n/3600),floor(n/60)%60,n%60)
end
local function stamp(offset) return os.date("%H:%M",p.time-round(offset)) end
local times={}
for i=0,6 do times[i+1]=seconds<360 and os.date("%H:%M:%S",p.time-round(seconds*(6-i)/6)) or stamp(seconds*(6-i)/6) end
local function samples(src,k)
    local list,peak={},0
    for i=0,k do
        local v=tonumber(src[tostring(i)]) or 0
        list[i+1]=max(0,v)
        peak=max(peak,v)
    end
    return list,max(peak,1)
end
local function axis(y,x,w,labels)
    for i=0,6 do
        local px=x+round(w*i/6)
        box(px,y-9,1,7,dim)
        txt(px,y,labels[i+1],14,ink,"c")
    end
end
local function gridlines(x,y,w,h)
    box(x,y,w+1,h,plot)
    for i=0,6 do box(x+w*i/6,y,1,h,grid) end
end
local function frame(y,h,title)
    panel(30,y,1090,h,title.radius,card)
    txt(575,y+6,title.title,21,white,"c")
end
local x,w=148,936

local statuses={}
for t,v in pairs(p.status_changes) do table.insert(statuses,{tonumber(t),v}) end
table.sort(statuses,function(a,b)return a[1]<b[1] end)
local function activity(t)
    for i=#statuses,1,-1 do if statuses[i][1]<=seconds*t then return statuses[i][2]==1 end end
    return false
end
local honey,peak=samples(series.rates,min(59,floor(seconds/60)))
local function curve(x,y,w,h,arr,limit,c,fill,second)
    local prev
    for i=0,w do
        local f=i*(#arr-1)/w
        local j=floor(f)+1
        local value=arr[j]+((arr[j+1] or arr[j])-arr[j])*(f%1)
        local py=y+h-round(math.clamp(value/limit,0,1)*h)
        if fill then
            local body=second and not activity(i/w) and second or fill
            box(x+i,py,1,y+h-py,body)
            if i%3==0 then
                for l=1,3 do
                    local gy=round(y+h*l/4)
                    if gy>=py then box(x+i,gy,1,1,dim) end
                end
            end
        end
        box(x+i,min(py,prev or py),1,abs(py-(prev or py))+2,c)
        prev=py
    end
end
frame(30,292,config.panels.rate)
gridlines(x,72,w,206)

for i=0,4 do
    local y=round(72+206*i/4)
    box(x,y,w,1,grid)
    txt(128,y-10,fmt(peak*(4-i)/4),14,ink,"r")
end
curve(x,72,w,206,honey,peak,green,color(0x537944),color(0x505860))
axis(292,x,w,times)
frame(346,186,config.panels.bag)
gridlines(x,386,w,104)
for i,v in ipairs({"100%","50%","0%"}) do
    local y=386+(i-1)*52
    box(x,y,w,1,grid)
    txt(128,y-10,v,14,ink,"r")
end
local bagColors={}
for j=0,19 do
    bagColors[j+1]=j<11 and mix(teal,green,j/11) or (j<15 and mix(green,gold,(j-11)/4) or mix(gold,red,(j-15)/4))
end

local prev=0
for i=0,w do
    local v=tonumber(p.backpack_values[tostring(round(i*seconds/w))])
    if v then prev=math.clamp(v,0,100) end
    local n=round(prev*1.04)
    box(x+i,490-n,1,n,color(0x265037))
    for j=1,n do
        if j>n-3 or i%2==0 and j>50 then
            box(x+i,490-j,1,1,bagColors[math.ceil(j/5.2)])
        end
    end
end
axis(502,x,w,times)
frame(556,966,config.panels.uptime)

local top=600
for k,item in ipairs(config.buffs) do
    local h=k<=7 and 88 or 30
    local mid=top+floor(h/2)
    gridlines(x,top,w,h-3)
    local key,label=item.key,item.label
    if key=="scorchingstar" then
        key=p.passive
        label=({scorchingstar="Scorch",gummystar="Gummy",popstar="Pop"})[key] or "Star"
    end
    local c=key=="popstar" and blue or key=="gummystar" and pink or tone(item.color)
    if key=="bear" then icon("bearVariants","bear1",53,mid,27)
    else icon("buffs",key,53,mid,k<=7 and 34 or 26) end
    txt(77,mid-10,label,14,ink)
    local count=floor(seconds/6)
    local arr,limit=samples(p.buff_values[key] or series.extra[key] or {},count)
    if k<=7 then
        if k==1 then
            local blueData,bluePeak=samples(p.buff_values.blueboost or {},count)
            limit=max(limit,bluePeak)
            curve(x,top+5,w,h-12,arr,limit,c,mix(plot,c,.18))
            curve(x,top+5,w,h-12,blueData,limit,blue)
            icon("buffs","blueboost",53,mid+23,18)
        else
            curve(x,top+5,w,h-12,arr,limit,c,mix(plot,c,.18))
        end
    else
        local shade=mix(plot,c,.72)
        for i=0,w-1 do
            if arr[1+round(i*count/w)]>0 then box(x+i,top+2,1,h-7,shade) end
        end
    end
    top+=h
end
axis(1494,x,w,times)
local sx=1144
panel(sx,30,426,1492,10,card)
local function rightPanel(y,h,title)
    panel(1166,y,382,h,title.radius,inner)
    txt(1357,y+8,title.title,21,white,"c",inner)
end
local function pie(cx,cy,r,percent,conv)
    for j=-r,r do
        local lim=floor(math.sqrt(r*r-j*j))
        for i=-lim,lim do
            local p=(math.atan2(i,-j)/(math.pi*2)+1)%1
            box(cx+i,cy+j,1,1,p<percent and green or (p<percent+conv and gold or slate))
        end
    end
end
local function stat(y,a,b)
    txt(1342,y,a,18,ink,"r",inner)
    txt(1362,y,b,18,white,nil,inner)
end
local function breakdown(y,g,c,times)
    pie(1240,y,47,g/100,c/100)
    for i,v in ipairs({"Gather","Convert","Other"}) do
        local yy=y-40+(i-1)*30
        box(1311,yy+5,12,12,({green,gold,slate})[i])
        txt(1331,yy,v,16,ink,nil,inner)
        txt(1476,yy,times[i],16,white,"r",inner)
        txt(1531,yy,({g,c,100-g-c})[i].."%",16,ink,"r",inner)
    end
end

local function splitTime(y,g,c,o)
    local total=max(1,g+c+o)
    local gp=round(100*g/total)
    breakdown(y,gp,min(100-gp,round(100*c/total)),{duration(g),duration(c),duration(o)})
end
local function mini(y,session)
    local xx,ww,hh=1251,276,119
    gridlines(xx,y,ww,hh)
    local arr={}
    local maxIndex=session and 180 or floor(seconds/60)
    local src=session and p.honey_12h or p.honey_values
    local high,low
    for i=0,maxIndex do
        local n=tonumber(src[tostring(i)])
        if n then
            if not session then n-=p.honey_values["0"] end
            table.insert(arr,n)
            high=max(high or n,n)
            low=min(low or n,n)
        end
    end
    if #arr==0 then txt(xx+ww/2,y+45,"No history",16,ink,"c",plot) return end
    if low==high then low=min(0,low) high=max(low+1,high) end
    for i,v in ipairs(arr) do arr[i]=v-low end
    for i=0,4 do
        local yy=y+round(i*hh/4)
        box(xx,yy,ww,1,grid)
        txt(1240,yy-10,fmt(high-(high-low)*i/4),14,ink,"r",inner)
    end
    if #arr==1 then disk(xx+ww,y+hh-round(arr[1]/(high-low)*hh),3,blue)
    else curve(xx,y,ww,hh,arr,high-low,session and blue or green,session and color(0x114773) or color(0x476636),not session and dim or nil) end
    local span=session and min(p.session_time,(#arr-1)*240) or seconds
    for i=0,3 do txt(xx+ww*i/3,y+125,stamp(span*(3-i)/3),14,ink,"c",inner) end
end
rightPanel(52,402,config.panels.hour)
stat(96,"Honey Earned",fmt(p.honey_earned))
stat(124,"Session / hour",fmt(p.honey_average))
splitTime(210,p.hourGatherTime,p.hourConvertTime,p.hourOtherTime)
mini(286,false)
rightPanel(474,426,config.panels.session)
stat(519,"Current Honey",fmt(series.current))
stat(546,"Session Honey",fmt(p.session_total))
stat(573,"Session Time",duration(p.session_time))
splitTime(660,p.gatherTime,p.convertTime,p.otherTime)
mini(734,true)
rightPanel(920,206,config.panels.buffs)
for i,key in ipairs({"clock","blessing","bloat","tideblessing","mondo"}) do
    local xx=1205+(i-1)*76
    local c=({gold,blue,aqua,teal,orange})[i]
    panel(xx-30,961,60,50,6,i==1 and gold or mix(inner,c,.24))
    icon("buffs",key,xx-3,984,43)
    panel(xx+2,989,29,21,3,plot)
    txt(xx+28,989,"x"..(p.static_buff_values[key] or 0),14,white,"r",plot)
    local name=({"Comforting","Motivating","Satisfying","Refreshing","Invigorating"})[i]
    local v=math.clamp(round(p.static_buff_values[name:lower()] or 0),0,100)
    disk(xx,1055,27,dim)
    if v>0 then
        for j=0,round(v*2) do
            local a=j*math.pi/100
            disk(xx+round(24*math.sin(a)),1055-round(24*math.cos(a)),3,c)
        end
    end
    disk(xx,1055,20,inner)
    txt(xx,1045,v.."%",14,white,"c",inner)

    icon("nectars",name,xx-19,1099,20)
    txt(xx+8,1089,name:sub(1,3):upper(),14,ink,"c",inner)
end
rightPanel(1146,151,config.panels.planters)
if not p.planters[1] then txt(1357,1220,"No active planters",18,ink,"c",inner) end
for i=1,min(3,#p.planters) do
    local item=p.planters[i]
    local xx=1231+(i-1)*126
    local planterName=tostring(item.name)
    if not icons.groups.planters[planterName] then
        for name in pairs(icons.groups.planters) do
            if name:lower():gsub("[^a-z]","")==planterName:lower():gsub("[^a-z]","") then planterName=name break end
        end
    end
    icon("planters",planterName,xx,1214,49)
    local field=tostring(item.field):gsub(" Field$",""):gsub(" Patch$",""):gsub(" Forest$","")
    txt(xx,1240,field:sub(1,12),14,white,"c",inner)
    txt(xx,1264,tostring(item.time):sub(1,12),14,ink,"c",inner)
end
rightPanel(1317,183,config.panels.stats)
local stats={"Collected Tickets","Total Boss Kills","Quests Done","Total Bug Kills","Total Planters","Total Sprouts","Total Vicious Kills","Total Windy Kills"}
for i,name in ipairs(stats) do
    local total=tonumber(p.stats[name]) or 0
    local row={({"Tickets","Boss kills","Quests","Bug kills","Planters","Sprouts","Vicious","Windy"})[i]}
    row[2]=fmt(total)
    row[3]=p.statsold and total-(tonumber(p.statsold[name]) or 0) or 0
    local xx=1181+floor((i-1)/4)*185
    local yy=1362+((i-1)%4)*30
    txt(xx,yy,row[1],16,ink,nil,inner)
    txt(xx+118,yy,row[2],16,white,"r",inner)
    if row[3]>0 then
        up(xx+128,yy+8,green)
        txt(xx+166,yy,fmt(row[3]),14,green,"r",inner)
    else txt(xx+150,yy,"-",16,ink,"r",inner) end
end
return finish()
end
