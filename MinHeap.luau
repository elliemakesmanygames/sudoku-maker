const Types=require("./Types")

const function Pop(heap:{Types.Key}):Types.Key
    local n = #heap
    if n==0 then return end
    
    const t=heap[1]
    heap[1],heap[n]=heap[n],heap[1]
    heap[n]=nil
    n=n-1

    local i=1
    while i*2<=n do
        const left,right=i*2,i*2+1
        local s=i
        if heap[left].entropy and heap[left].entropy<heap[s].entropy then
            s=left
        end 
        if heap[right].entropy and heap[right].entropy<heap[s].entropy then
            s=right
        end
        
        if s~=i then
            heap[s],heap[i]=heap[i],heap[s]
            i=s
        else
            break
        end
    end

    return t
end

const function Push(heap:{Types.Key},k:Types.Key):()
    local n=#heap
    
    heap[n+1]=k
    n=n+1  

    local i=n
    while i>1 and heap[i].entropy<=heap[i//2].entropy do
        const par=i//2
        heap[i],heap[par]=heap[par],heap[i]
        i=par
    end
end

return {
    Pop=Pop,
    Push=Push,
}