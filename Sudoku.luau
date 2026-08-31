--!strict
type SudokuMethods={
    NewBoard:()->buffer,
    Generate:(seed:number?)->()->{number},
}

const RowSize=9;
const SudokuSize=RowSize^2

const CellBitSize=9;
const BufferSize=math.ceil((SudokuSize * CellBitSize)/8)

const Terminator=0b0
const StackTerminator=-0b1

const SudokuMethods={}
const BacktrackStack={}

const function _Backtrack(board:buffer,stack:{ number }):(number,number,number)
	while #stack>0 do
		const cell=table.remove(BacktrackStack) :: number
		
		if cell==StackTerminator then
			const prevValue = table.remove(stack) :: number
            const prevMask = table.remove(stack) :: number
            const prevIndex = table.remove(stack) :: number
			return prevValue,prevMask,prevIndex
		end

		const bitPos=table.remove(BacktrackStack) :: number
		buffer.writebits(board,bitPos,CellBitSize,cell)
	end
	error("unsolvable grid configuration")
end

const function _GetCellSuperposition(cell:number):{number}
	const t=table.create(CellBitSize)

	for i=0,CellBitSize-1 do
		const b=bit32.lshift(1,i)
		if bit32.band(cell,b)~=0 then t[#t+1]=i+1 end
	end

	return t :: {number}
end

const function _BakeAdjacentCells(board:buffer):{{number}}
	const t=table.create(SudokuSize)
	const n=(RowSize/3)^2+((4/3)*RowSize)-1

	-- i vibecoded this part, sorry
	for i=0,SudokuSize-1 do
		const adj=table.create(n)
		const row,column=i//RowSize,i%RowSize
		const seen=table.create(n+1)
		seen[i]=true

		for c=0,RowSize-1 do
			const peer=row*RowSize+c
			if seen[peer]==false then
				seen[peer]=true
				adj[#adj+1]=peer
			end
		end

		for r=0,RowSize-1 do
			const peer=r*RowSize+column
			if seen[peer]==false then
				seen[peer]=true
				adj[#adj+1]=peer
			end
		end

		const rowStart,colStart=(row//3)*3,(column//3)*3
		for r=rowStart,rowStart+2 do
			for c=colStart,colStart+2 do
				const peer = r*RowSize+c
				if seen[peer]==false then
					seen[peer] = true
					adj[#adj+1]=peer
				end
			end
		end
		t[i*CellBitSize]=adj
	end

	return t :: {{number}}
end

const function _Propagate(board:buffer,adjCells:{{number}},pos:number,value:number):boolean
	const cell=buffer.readbits(board,pos,CellBitSize)
	const adjacents:{number}=adjCells[pos]
	
	for _,id in adjacents do
		const adjCell=buffer.readbits(board,id*CellBitSize,CellBitSize)
		const newCell=bit32.band(adjCell,bit32.bnot(bit32.lshift(0b1,value-1)))
		if newCell == 0 then return false end

		if newCell~=adjCell then 
			table.insert(BacktrackStack,id*CellBitSize)
			table.insert(BacktrackStack,adjCell)
			buffer.writebits(board,id*CellBitSize,CellBitSize,newCell) 
		end
	end

	return true
end

function SudokuMethods.NewBoard() 
	const board=buffer.create(BufferSize)
	const frac=math.ceil((BufferSize%1)*8)

	for i=0,SudokuSize-1 do buffer.writebits(board, i*CellBitSize, CellBitSize, (2^CellBitSize)-1) end
	buffer.writebits(board, BufferSize*8-frac, frac, Terminator*frac)
	return board
end

function SudokuMethods.Generate(seed:number?)
	return coroutine.wrap(function()
		math.randomseed(seed or os.clock())

		const board=SudokuMethods.NewBoard()
		const baked=_BakeAdjacentCells(board) 
		local i=0

		while i<SudokuSize do
			const key=i*CellBitSize
			const currentCell=buffer.readbits(board,key,CellBitSize)

			const cellSuperpos= _GetCellSuperposition(currentCell)

			if #cellSuperpos == 0 then
				const fValue,fMask,fKey=_Backtrack(board,BacktrackStack)
				const target=bit32.lshift(1,fValue-1)
				const prunedCell=bit32.band(fMask,bit32.bnot(target))
				buffer.writebits(board,fKey*CellBitSize,CellBitSize,prunedCell)

				i = fKey
				continue
			end

			const vrandom=cellSuperpos[math.random(1,#cellSuperpos)]

            table.insert(BacktrackStack,i)
            table.insert(BacktrackStack,currentCell)
            table.insert(BacktrackStack,vrandom)
			table.insert(BacktrackStack,StackTerminator)

			const newCell=bit32.lshift(0b1,vrandom-1)
			buffer.writebits(board,key,CellBitSize,newCell)

			const s=_Propagate(board,baked,key,vrandom)
			if s==false then 
				const fValue,fMask,fKey=_Backtrack(board,BacktrackStack)
				const target=bit32.lshift(1,fValue-1)
                const prunedCell=bit32.band(fMask,bit32.bnot(target))
                buffer.writebits(board,fKey*CellBitSize,CellBitSize,prunedCell)

                i=fKey
				continue
			end

			i+=1
		end

		const results=table.create(SudokuSize)
		for j=0,SudokuSize-1 do
			const cell=buffer.readbits(board,j*CellBitSize,CellBitSize)
			results[j+1]=bit32.countrz(cell)+1
		end

		coroutine.yield(results)
	end)
end

return SudokuMethods