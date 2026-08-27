const MinHeapMethods=require("./MinHeap")
const Types = require("./Types")

const RowSize=9;
const SudokuSize=RowSize^2

const CellBitSize=9;
const BufferSize=math.ceil((SudokuSize * CellBitSize)/8)

const Terminator=0b0

const SudokuMethods={}

const function _GetCellEntropy(cell:number):number
	const arr=table.create(CellBitSize)
	local n=0

	while n<=CellBitSize do
		const bit=bit32.extract(cell,n,1)
		if bit==0b1 then
			arr[n+1]=bit
		end
		n+=1
	end

	return #arr
end

const function _GetCellSuperposition(cell:number):{number}
	const t=table.create(CellBitSize)

	for i=0,CellBitSize-1 do
		const b=bit32.lshift(1,i)
		if bit32.band(cell,b)~=0 then t[#t+1]=i end
	end

	return t
end

const function _BakeAdjacentCells(board:buffer):{{number}}
	const t=table.create(SudokuSize)
	const n=(RowSize/3)^2+((4/3)*RowSize)-1

	for i=0,SudokuSize-1 do
		const adj=table.create(n)
		const row,column=i//RowSize,i%RowSize

		for j=0,RowSize-1 do
			if j ~= column then adj[#adj+1]=row*9+j end
			if j ~= row then adj[#adj+1]=j*9+column end
		end

		const rowStart,colStart=row//3*3,column//3*3

		for c=rowStart,rowStart+(RowSize/3-1) do
			for r=0,RowSize-1 do
				if c~=column and r~=row then adj[#adj+1]=r*9+c end
			end
		end

		t[i*CellBitSize]=adj
	end

	return t
end

const function _Propagate(board:buffer,adjCells:{number},entropy_heap:{Types.Key},pos:number,value:number):()
	const cell=buffer.readbits(board,pos,CellBitSize)
	const adjacents=adjCells[pos]
	
	for _,id in adjacents do
		const adjCell=buffer.readbits(board,id*CellBitSize,CellBitSize)
		const newCell=bit32.band(adjCell,bit32.bnot(bit32.lshift(0b1,value-1)))

		if newCell~=adjCell then
			const entropy=_GetCellEntropy(newCell)
			buffer.writebits(board,id*CellBitSize,CellBitSize,newCell)
			MinHeapMethods.Push(entropy_heap,{pos=id*CellBitSize,entropy=entropy})
		end
	end
end

function SudokuMethods.NewBoard():buffer 
	const board=buffer.create(BufferSize)
	const frac=math.ceil((BufferSize%1)*8)

	for i=0,SudokuSize-1 do buffer.writebits(board, i*CellBitSize, CellBitSize, (2^CellBitSize)-1) end
	buffer.writebits(board, BufferSize*8-frac, frac, Terminator*frac)
	return board
end

function SudokuMethods.Generate(seed:number?):Types.Return
	return coroutine.wrap(function()
		math.randomseed(seed or os.clock())

		const board=SudokuMethods.NewBoard()
		const baked=_BakeAdjacentCells(board) 
		const entropy_heap,results=table.create(SudokuSize),table.create(SudokuSize)

		for i=0,SudokuSize-1 do MinHeapMethods.Push(entropy_heap,{pos=i*CellBitSize,entropy=9}) end
		print(entropy_heap)

		for _=1,SudokuSize do
			const key=MinHeapMethods.Pop(entropy_heap)
			const currentCell=buffer.readbits(board,key.pos,CellBitSize)

			const cellSuperpos=_GetCellSuperposition(currentCell)
			const vrandom=cellSuperpos[math.random(1,#cellSuperpos)]
			const newCell=bit32.lshift(0b1,vrandom-1)

			buffer.writebits(board,key.pos,CellBitSize,newCell)
			_Propagate(board, baked, entropy_heap, key.pos, vrandom)
		end

		for i=0,SudokuSize-1 do 
			const cell=buffer.readbits(board,i*CellBitSize,9)
			results[i+1]=bit32.countrz(cell)+1
		end

		coroutine.yield(results)
	end)
end

return SudokuMethods