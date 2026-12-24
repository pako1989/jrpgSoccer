import torch, time, gc
from diffusers import StableDiffusionXLPipeline, EulerDiscreteScheduler, EulerAncestralDiscreteScheduler
torch.set_num_threads(4)
NEG="lowres, bad anatomy, bad hands, text, error, missing finger, extra digits, fewer digits, cropped, worst quality, low quality, low score, bad score, average score, signature, watermark, username, blurry"
def load(light=True):
    p=StableDiffusionXLPipeline.from_single_file('/home/user/models/ani-opt.safetensors',config='/home/user/models/ani',local_files_only=True,torch_dtype=torch.bfloat16,add_watermarker=False)
    if light:
        p.load_lora_weights('/home/user/models/lora/l8.safetensors'); p.fuse_lora(); p.unload_lora_weights()
        p.scheduler=EulerDiscreteScheduler.from_config(p.scheduler.config,timestep_spacing='trailing',prediction_type='epsilon')
    else: p.scheduler=EulerAncestralDiscreteScheduler.from_config(p.scheduler.config)
    p.unet.to(memory_format=torch.channels_last); p.vae.to(memory_format=torch.channels_last)
    p.set_progress_bar_config(disable=True)
    return p
def gen(p,prompt,seed,w=832,h=1024,steps=8,cfg=1.0,neg=NEG):
    t=time.time()
    with torch.inference_mode():
        im=p(prompt,negative_prompt=neg if cfg>1 else None,width=w,height=h,num_inference_steps=steps,guidance_scale=cfg,generator=torch.Generator().manual_seed(seed)).images[0]
    print('%.0fs'%(time.time()-t),flush=True)
    return im
