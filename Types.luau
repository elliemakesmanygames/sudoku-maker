export type Return=()->({ number })
export type Key={ pos: number, entropy: number }

export type SudokuMethods={
    NewBoard:()->buffer,
    Generate:(seed:number?)->Return,
}

export type HeapMethods={
    Pop:(heap:{Key})->Key,
    Push:(heap:{Key},k:Key)->()
}

return {}