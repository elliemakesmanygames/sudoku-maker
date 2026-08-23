const MinHeapMethods=require("./MinHeap")
const Types = require("./Types")

const RowSize=9;
const SudokuSize=RowSize^2

const CellBitSize=9;
const BufferSize=math.ceil((SudokuSize * CellBitSize)/8)

const Terminator=0b0

const SudokuMethods={}
const Adjacents=table.create(SudokuSize)

const function _GetCellSuperposition(cell:number)
    local t=table.create(CellBitSize)

    for i=0,CellBitSize-1 do
        const b=bit32.lshift(1,i)
        if bit32.band(cell,b)==1 then t[#t+1]=i
    end

    return t
end

const function _BakeAdjacentCells(t:{{number}},board:buffer):()
    const n=(RowSize/3)^2+((4/3)*RowSize)-1

    for i=0,SudokuSize-1 do
        const adj=table.create(n)

        const id=i*CellBitSize
        const cell=buffer.readbits(board,id,CellBitSize)
        const row,column=i//RowSize,i%RowSize

        t[id]=adj
    end
end

const function _Propagate(board:buffer,pos:number,value:number)
    const cell=buffer.readbits(board,pos,CellBitSize)
    const adjacents=Adjacents[pos]

    for _,id in adjacents do
        const adjCell=buffer.readbits(board,id,CellBitSize)
        const newCell=bit32.band(adjCell,bit32.bnot(bit32.lshift(0b1,value-1)))
        
        buffer.writebits(board,id,CellBitSize,newCell )
    end

    -- 1. Look through adjacent bits in same row, column and grid.
    -- 2. Update superposition in buffer.
    -- 3. Update heap.
end

function SudokuMethods.NewBoard():buffer 
    const board=buffer.create(BufferSize)
    const frac=math.ceil((BufferSize%1)*8)

    for i=0,SudokuSize do buffer.fill(board, i*CellBitSize, (2^CellBitSize)-1) end
    buffer.writebits(board, BufferSize*8-frac, frac, Terminator*frac)
    return board
end

function SudokuMethods.Generate(seed:number?):Types.Return
    seed=seed or math.randomseed(os.clock())
    return coroutine.wrap(function()
        const board=SudokuMethods.NewBoard() 
        const entropy_heap,results=table.create(SudokuSize),table.create(SudokuSize)
        _BakeAdjacentCells(Adjacents,board)

        for i=0,SudokuSize-1 do MinHeapMethods.Push(entropy_heap,{i*CellBitSize,9}) end
        
        for _=1,SudokuSize do
            const key=MinHeapMethods.Pop(entropy_heap)
            const currentCell=buffer.readbits(board,key.pos,CellBitSize)

            const cellSuperpos=_GetCellSuperposition(currentCell)
            const vrandom=cellSuperpos[math.random(1,#cellSuperpos)]
            const newCell=bit32.lshift(0b1,vrandom-1)

            buffer.writebits(board,key.pos,CellBitSize,newCell)
            _Propagate(board, key.pos, vrandom)
        end
  
        for i=0,SudokuSize-1 do 
            const cell=buffer.readbits(board,i*CellBitSize,9)
            results[i+1]=bit32.countrz(cell)+1
        end
        
        coroutine.yield(results)
    end)
end

return SudokuMethods