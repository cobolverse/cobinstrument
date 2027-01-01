// SPDX-License-Identifier: MIT
import { compile } from './engine/vendor/cobgl/src/cobgl.js'

export function building(code) {
  const { L, RUN } = new Function(compile(code, { target: 'js', file: 'BUILDING.cob' }).code)()
  return (action, total, selection=1, room=1, depth=0) => {
    Object.assign(L, { ACTION_ID:action, TOTAL_STEPS:total, SELECTION_ID:selection,
                       ROOM_ID:room, RANGE_DEPTH:depth })
    RUN()
    return [L.STEP_NO, L.PLACE_X, L.PLACE_Z, L.ELEVATION]
  }
}
