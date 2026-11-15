function classifyError(error){
 const authError=typeof error?.code==='string'&&error.code.startsWith('auth/');
 const status=Number.isInteger(error?.status)&&error.status>=400&&error.status<=599?error.status:authError?401:500;
 return {status,authError,code:typeof error?.code==='number'?error.code:authError?'auth-error':'application-error',message:authError?'Tu sesión ya no es válida. Inicia sesión nuevamente.':status===500?'No se pudo completar la operación':error.message};
}
module.exports={classifyError};
