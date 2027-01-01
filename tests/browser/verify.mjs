// SPDX-License-Identifier: MIT
// TC-PAGE-002 TC-PAGE-007. Compare full event streams on both runtimes.
import { readFileSync,writeFileSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import assert from 'node:assert/strict'
import { building } from '../../site/state.js'
const program=readFileSync('site/BUILDING.cob','utf8')
const record=program.slice(program.indexOf('       01 BUILD-REC.'),program.indexOf('       PROCEDURE DIVISION'))
writeFileSync('build/driver.cbl',`       IDENTIFICATION DIVISION.
       PROGRAM-ID. STATECHECK.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
${record}
       01 ONE-LINE PIC X(50).
       01 PARTS.
          02 PART-TEXT PIC X(5) OCCURS 5.
       PROCEDURE DIVISION.
           PERFORM 25000 TIMES
               ACCEPT ONE-LINE
               MOVE SPACES TO PARTS
               UNSTRING ONE-LINE DELIMITED BY SPACE
                   INTO PART-TEXT(1) PART-TEXT(2) PART-TEXT(3)
                   PART-TEXT(4) PART-TEXT(5)
               END-UNSTRING
               COMPUTE ACTION-ID = FUNCTION NUMVAL(PART-TEXT(1))
               COMPUTE TOTAL-STEPS = FUNCTION NUMVAL(PART-TEXT(2))
               COMPUTE SELECTION-ID = FUNCTION NUMVAL(PART-TEXT(3))
               COMPUTE ROOM-ID = FUNCTION NUMVAL(PART-TEXT(4))
               COMPUTE RANGE-DEPTH = FUNCTION NUMVAL(PART-TEXT(5))
               CALL "BUILDING" USING BUILD-REC
               DISPLAY STEP-NO SPACE PLACE-X SPACE PLACE-Z
                   SPACE ELEVATION
           END-PERFORM
           STOP RUN.
`)
execFileSync('cobc',['-x','-Wall','-Werror','-o','build/driver','build/driver.cbl','site/BUILDING.cob'])
const transition=building(program), data=[], expected=[]
let seed=5
const rnd=n=>(seed=seed*48271%2147483647)%n
for(let i=0;i<5000;++i) {
  const total=1+rnd(512)
  for(const action of [0,1,2,1,0]){
    const values=[action,total,1+rnd(total),1+rnd(8),rnd(17)]
    const result=transition(...values)
    if(!action) assert.equal(result[0],1)
    expected.push(result)
    data.push(values.join(' '))
  }
}
const answer=execFileSync('build/driver',{input:data.join('\n')+'\n',maxBuffer:4<<20})
const observed=answer.toString().trim().split('\n').map(line=>line.split(' ').map(Number))
assert.deepEqual(observed,expected)
console.log("BUILDING matches 5000 GnuCOBOL sequences, 25000 transitions")
