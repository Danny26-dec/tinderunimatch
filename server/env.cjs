const fs=require('node:fs');const path=require('node:path');const {parseEnv}=require('node:util');
const keys=['CLOUDINARY_CLOUD_NAME','CLOUDINARY_API_KEY','CLOUDINARY_API_SECRET'];
function loadLocalEnv(){
 if(process.env.MATCHU_ENV==='emulator')return {source:'emulator',fileRead:false};
 if(process.env.MATCHU_ENV==='production'){
  const metadata={source:'server-environment',fileRead:false,present:{},trimmed:[],replacedInherited:[]};
  for(const key of keys){metadata.present[key]=typeof process.env[key]==='string'&&process.env[key].trim().length>0;if(process.env[key]!==undefined){const value=process.env[key].trim();if(value!==process.env[key])metadata.trimmed.push(key);process.env[key]=value;}}
  return metadata;
 }
 const file=path.resolve(__dirname,'../.env.local');const metadata={source:'.env.local',fileRead:false,present:{},trimmed:[],replacedInherited:[]};
 if(!fs.existsSync(file))return metadata;
 const parsed=parseEnv(fs.readFileSync(file,'utf8').replace(/^\uFEFF/,''));metadata.fileRead=true;
 for(const key of keys){metadata.present[key]=Object.hasOwn(parsed,key);if(!metadata.present[key])continue;const normalized=parsed[key].trim();if(normalized!==parsed[key])metadata.trimmed.push(key);if(process.env[key]!==undefined&&process.env[key]!==normalized)metadata.replacedInherited.push(key);process.env[key]=normalized;}
 return metadata;
}
module.exports={loadLocalEnv};
