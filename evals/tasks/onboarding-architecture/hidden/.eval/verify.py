# SPDX-License-Identifier: MIT
import yaml
data=yaml.safe_load(open('project.yaml'))
answers=yaml.safe_load(open('ANSWERS.yaml'))
assert answers['entry']==data['architecture']['entry_points'][0]['program']
assert answers['score']==data['quality']['mutation']['min_score']
assert answers['dependencies']==next(x['depends_on'] for x in data['architecture']['components'] if x['name']=='app')
assert answers['interface']==next(i['spec'] for i in data['interfaces'] if i['name']=='cobinstrument-map')
