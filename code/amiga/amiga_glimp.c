/*
===========================================================================
Copyright (C) 1999-2005 Id Software, Inc.

This file is part of Quake III Arena source code.

Quake III Arena source code is free software; you can redistribute it
and/or modify it under the terms of the GNU General Public License as
published by the Free Software Foundation; either version 2 of the License,
or (at your option) any later version.

Quake III Arena source code is distributed in the hope that it will be
useful, but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with Foobar; if not, write to the Free Software
Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301  USA
===========================================================================
*/

#include "../renderer/tr_local.h"
#include "../client/client.h"
#include "amiga_local.h"

#pragma pack(push,2)

#include <exec/exec.h>
#include <exec/memory.h>
#include <exec/execbase.h>
#include <intuition/intuition.h>
#include <graphics/gfx.h>
#include <cybergraphx/cybergraphics.h>
#include <clib/alib_protos.h>
#include <proto/exec.h>
#include <proto/intuition.h>
#include <proto/cybergraphics.h>

#ifdef __PPC__
#if defined(__GNUC__)
#include <powerpc/powerpc_protos.h>
#else
#include <powerpc/powerpc.h>
#include <proto/powerpc.h>
#endif
#endif

#pragma pack(pop)

#include <mgl/gl.h>

extern cvar_t *r_finish;
cvar_t *r_closeworkbench;
cvar_t *r_guardband;
cvar_t *r_vertexbuffersize;
cvar_t *r_glbuffers;
cvar_t *r_perspective_fast;
cvar_t *r_mintriarea;

extern cvar_t *in_nograb;

struct MsgPort *Sys_EventPort = 0;
struct Window *win = NULL;

void (APIENTRYP qglActiveTextureARB) (GLenum texture);
void (APIENTRYP qglClientActiveTextureARB) (GLenum texture);
void (APIENTRYP qglMultiTexCoord2fARB) (GLenum target, GLfloat s, GLfloat t);

void (APIENTRYP qglLockArraysEXT) (GLint first, GLsizei count);
void (APIENTRYP qglUnlockArraysEXT) (void);

void GLimp_RenderThreadWrapper( void *stub ) {}
void GLimp_SetGamma( unsigned char red[256], unsigned char green[256], unsigned char blue[256] ) {}
void GLW_InitGamma(void) {}
void GLW_RestoreGamma(void) {}

extern qboolean mouse_avail;
extern qboolean mhandler;
qboolean windowmode; // IN_Frame check

extern void mglv3d_log(const char *msg);

static qboolean GLW_StartDriverAndSetMode( int mode, int colorbits, qboolean fullscreen )
{
	//BOOL useStencil = /*TRUE*/ FALSE;
	int depth;

	ri.Printf(PRINT_ALL, "...setting mode %d:", mode);

	if (!R_GetModeInfo( &glConfig.vidWidth, &glConfig.vidHeight, &glConfig.windowAspect, mode))
	{
		ri.Printf(PRINT_ALL, " invalid mode\n");
		return qfalse;
	}

	depth = colorbits;

	if(depth != 15 && depth != 16 && depth != 24 && depth != 32)
		depth = 16;
	
	ri.Printf( PRINT_ALL, " %d %d %s\n", glConfig.vidWidth, glConfig.vidHeight, fullscreen ? "fullscreen" : "windowed" );

	r_vertexbuffersize  = Cvar_Get("r_vertexbuffersize", "4096", CVAR_ARCHIVE | CVAR_LATCH);
	r_glbuffers  = Cvar_Get("r_glbuffers", "3", CVAR_ARCHIVE);
	r_guardband  = Cvar_Get("r_guardband", "0", CVAR_ARCHIVE | CVAR_LATCH);
	r_closeworkbench = Cvar_Get("r_closeworkbench", "0", CVAR_ARCHIVE);
	r_perspective_fast = Cvar_Get("r_perspective_fast", "0", CVAR_ARCHIVE | CVAR_LATCH);
	r_mintriarea = Cvar_Get("r_mintriarea", "0", CVAR_ARCHIVE | CVAR_LATCH);

	mglChoosePixelDepth(depth); // default 16

	if(!fullscreen)
	{
		mglChooseWindowMode(GL_TRUE);
		Cvar_Set("r_glbuffers", "2");
	}

	else
	{
		mglChooseWindowMode(GL_FALSE);
		Cvar_Set("r_glbuffers", "3");

		if (r_closeworkbench->value)
			mglProposeCloseDesktop(GL_TRUE);
	}

	mglChooseNumberOfBuffers( (int)r_glbuffers->value );

	if(r_guardband->value)
	{
		mglChooseGuardBand(GL_TRUE);
		ri.Printf(PRINT_ALL, "guardband on\n");
	}

	else
	{
		mglChooseGuardBand(GL_FALSE);
		ri.Printf(PRINT_ALL, "guardband off\n");
	}

	/*
	** surgeon: The highest number of verts is 4096
	** (max point-particles) and in that case no clipping-space
	** is needed. However, plenty of clippingspace is needed for
	** locked vertexarrays which offsets the transformation to
	** buffersize/4
	**/

	/*
	** MAX_VERTS is 2048 (for alias models) 
	** MiniGL offsets clip/transform to either 
	** buffersize/2 or buffersize/4 for glDrawElements 
	** Therefore 4096 is enough for the vertexbuffer 
	*/

	/*
	** The multitexture buffer is able to store
	** buffersize/4 polygons after backface-culling, which
	** means that 4096 is able to store 1024 polys with
	** max 4096 verts in total (tightly packed)
	*/

	mglChooseVertexBufferSize( (int)r_vertexbuffersize->value ); // 2048 - 4096 - 16384 //

	ri.Printf(PRINT_ALL, "vertexbuffersize %d\n", (int)r_vertexbuffersize->value );

	/* Real hardware polygon offset needs no opt-in any more (2026-09-10):
	 * tr_shade.c's glEnable(GL_POLYGON_OFFSET_FILL) + glPolygonOffset(
	 * r_offsetFactor, r_offsetUnits) drive MiniGLV3D directly. The stall that
	 * once gated it is fixed (leftover reserved bits in replayed CL packets). */

	if(!mglCreateContext(0, 0, glConfig.vidWidth, glConfig.vidHeight))
	{
		return qfalse;
	}

	if (fullscreen) // && r_glbuffers->value == 3)
	{
		mglEnableSync(GL_FALSE);
		ri.Printf(PRINT_ALL, "triplebuffer enabled\n");
		ri.Printf(PRINT_ALL, "sync disabled\n");
		windowmode = qfalse;
	}

	else
	{
		mglEnableSync(GL_TRUE);
		windowmode = qtrue;
	}

	mglLockMode(MGL_LOCK_SMART);

	/*
	if (r_finish)
		mglEnableSync(r_finish->integer);

	else
		mglEnableSync(GL_TRUE);
	*/

	glConfig.colorBits = depth; // colorbits;
	/* 16 -> 32 on 2026-09-05: MiniGLV3D's depth buffer moved from D16 to D32F
	 * after milestone_l26_depth_precision measured D16 losing a 1.0
	 * world-unit separation between z=300 and z=1000 under a Quake-shaped
	 * frustum -- well inside real map scale, and exactly the scale decals and
	 * shadows sit at. This field is purely a REPORT of what the driver has;
	 * there is no MiniGL pixel-format negotiation to request it, so changing
	 * it here does not select anything. It is user-visible in two places
	 * (the console's PIXELFORMAT line, tr_init.c, and the video menu's
	 * Z(%d-bits), ui_video.c), and leaving it at 16 would simply have been
	 * false. Note r_depthbits is registered (tr_init.c) and honoured by the
	 * SDL backend, but has never done anything on this port. */
	glConfig.depthBits = 32;
	glConfig.stencilBits = 0;

	/*
	if (glConfig.hardwareType == GLHW_3DFX_2D3D)
	{
		glConfig.depthBits = 16;
		glConfig.stencilBits = 0;
	}

	else
	{
		glConfig.depthBits = 16;
		glConfig.stencilBits = 8;
	}
	*/

	glConfig.isFullscreen = fullscreen;
	
	// test - Cowcat
	if(r_perspective_fast->value)
	{
		glHint (GL_PERSPECTIVE_CORRECTION_HINT, GL_FASTEST);
		ri.Printf(PRINT_ALL, "GL_Perspective_Correction_hint: fast\n");
	}

	if(r_mintriarea->value) // screenwidth *screenheight/75000 (rounded)
	{
		mglMinTriArea(r_mintriarea->value);
		ri.Printf(PRINT_ALL, "MinTriArea: %1.1f\n", r_mintriarea->value);
	}
	//

	// The GL clear is issued in GLimp_Init, after ModifyIDCMP -- doing it
	// here would mean real GPU clear/submit work before window/IDCMP
	// setup is finished, unlike glquake's proven-safe ordering (only a
	// trivial glEnable(GL_DITHER) in the equivalent spot).

	return qtrue;
}
	
static void GLW_Shutdown(void)
{
	mglDeleteContext();

	MGLTerm();

	Sys_EventPort = NULL;
}

static qboolean GLW_LoadOpenGL()
{
	qboolean fullscreen;
	
	if ( MGLInit() )
	{
		fullscreen = r_fullscreen->integer;
		
		if (!GLW_StartDriverAndSetMode(r_mode->integer, r_colorbits->integer, fullscreen))
		{
			if (r_mode->integer != 3)
			{
				if (!GLW_StartDriverAndSetMode(3, r_colorbits->integer, fullscreen))
				{
					MGLTerm();
					return qfalse;
				}
			}
		}
		
		return qtrue;
	}

	ri.Printf(PRINT_ALL, "failed\n");

	MGLTerm();
	
	return qfalse;
}

void GLW_StartOpenGL(void)
{
	GLW_LoadOpenGL();
}

static void stub_glMultiTexCoord2fARB(GLenum target, GLfloat s, GLfloat t)
{
	glMultiTexCoord2fARB(target, s, t);
}

static void stub_glActiveTextureARB(GLenum texture)
{
	glActiveTextureARB(texture);
}

/* Real vertex-array multitexture (2026-08-25, r_vertexLight=0 stall fix):
 * MiniGLV3D now has a real glClientActiveTextureARB (vertexarray.c) --
 * see this file's own GL_ARB_multitexture detection block below for why
 * this was never wired up before. */
static void stub_glClientActiveTextureARB(GLenum texture)
{
	glClientActiveTextureARB(texture);
}

static void stub_glLockArraysEXT(GLint first, GLsizei count)
{
	glLockArrays(first, count);
}

static void stub_glUnlockArraysEXT()
{
	glUnlockArrays();
}

static void GLW_InitExtensions( void )
{
	if ( !r_allowExtensions->integer )
	{
		ri.Printf( PRINT_ALL, "*** IGNORING OPENGL EXTENSIONS ***\n" );
		return;
	}

	ri.Printf( PRINT_ALL, "Initializing OpenGL extensions\n" );

	// GL_S3_s3tc
	glConfig.textureCompression = TC_NONE;

	#if 0
	if ( strstr( glConfig.extensions_string, "GL_S3_s3tc" ) )
	{
		if ( r_ext_compressed_textures->integer )
		{
			glConfig.textureCompression = TC_S3TC;
			ri.Printf( PRINT_ALL, "...using GL_S3_s3tc\n" );
		}

		else
		{
			glConfig.textureCompression = TC_NONE;
			ri.Printf( PRINT_ALL, "...ignoring GL_S3_s3tc\n" );
		}
	}

	else
	#endif
	{
		ri.Printf( PRINT_ALL, "...GL_S3_s3tc not found\n" );
	}

	// GL_EXT_texture_env_add
	glConfig.textureEnvAddAvailable = qfalse;

	#if 0
	if ( strstr( glConfig.extensions_string, "EXT_texture_env_add" ) )
	{
		if ( r_ext_texture_env_add->integer )
		{
			glConfig.textureEnvAddAvailable = qtrue;
			ri.Printf( PRINT_ALL, "...using GL_EXT_texture_env_add\n" );
		}

		else
		{
			glConfig.textureEnvAddAvailable = qfalse;
			ri.Printf( PRINT_ALL, "...ignoring GL_EXT_texture_env_add\n" );
		}
	}

	else
	#endif
	{
		ri.Printf( PRINT_ALL, "...GL_EXT_texture_env_add not found\n" );
	}

	// GL_ARB_multitexture

	/* Real vertex-array multitexture (2026-08-25, r_vertexLight=0 stall
	 * fix): re-enabled -- MiniGLV3D now has a real glClientActiveTextureARB
	 * (vertexarray.c) wired up to real per-unit texcoord arrays, so the
	 * "minigl has no support for varray multitexture" reason this was
	 * disabled no longer applies. The extension-string check itself was
	 * always correct (MiniGLV3D really does advertise
	 * "GL_MGL_ARB_multitexture", others.c) -- only the #if 0 disabled it. */
	if ( strstr( glConfig.extensions_string, "GL_MGL_ARB_multitexture" )  )
	{
		if ( r_ext_multitexture->integer )
		{
			if ( 1 )
			{
				//qglGetIntegerv( GL_MAX_TEXTURE_UNITS_ARB/*GL_MAX_ACTIVE_TEXTURES_ARB*/, &glConfig.maxActiveTextures );
				GLint glint = 0;
				qglGetIntegerv( GL_MAX_TEXTURE_UNITS_ARB, &glint );
				glConfig.numTextureUnits = (int) glint;

				if ( glConfig.numTextureUnits > 1 )
				{
					qglMultiTexCoord2fARB = stub_glMultiTexCoord2fARB;
					qglActiveTextureARB = stub_glActiveTextureARB;
					qglClientActiveTextureARB = stub_glClientActiveTextureARB;

					ri.Printf( PRINT_ALL, "...using GL_ARB_multitexture\n" );
				}

				else
				{
					qglMultiTexCoord2fARB = NULL;
					qglActiveTextureARB = NULL;
					qglClientActiveTextureARB = NULL;

					ri.Printf( PRINT_ALL, "...not using GL_ARB_multitexture, < 2 texture units\n" );
				}
			}
		}

		else
		{
			ri.Printf( PRINT_ALL, "...ignoring GL_ARB_multitexture\n" );
		}
	}

	else
	{
		//ri.Printf( PRINT_ALL, "...GL_ARB_multitexture not found\n" );
		ri.Printf( PRINT_ALL, "...not using GL_ARB_multitexture\n" );
	}

	// GL_EXT_compiled_vertex_array

	#if 0 // hardcoded in tr_shade.c - Cowcat

	if ( strstr( glConfig.extensions_string, "GL_EXT_compiled_vertex_array" ) && ( glConfig.hardwareType != GLHW_RIVA128 ) )
	{
		if ( r_ext_compiled_vertex_array->integer )
		{
			qglLockArraysEXT = stub_glLockArraysEXT; 
			qglUnlockArraysEXT = stub_glUnlockArraysEXT;
 
			ri.Printf( PRINT_ALL, "...using GL_EXT_compiled_vertex_array\n" );
		}

		else
		{
			ri.Printf( PRINT_ALL, "...ignoring GL_EXT_compiled_vertex_array\n" );
		}
	}

	else
	#endif
	{
		//ri.Printf( PRINT_ALL, "...GL_EXT_compiled_vertex_array not found\n" );	
		ri.Printf( PRINT_ALL, "...using GL_EXT_compiled_vertex_array\n" ); 
	}
}

/* BUILD VERSION MARKER: bumped by hand on every rebuild, same permanent
 * convention as glquake's own MGLV3D_GLQUAKE_BUILD_VERSION (gl_vidamiga.c)
 * and Quake2's own REF_GL_BUILD_VERSION (gl_rmain.c) -- logged
 * unconditionally, first thing GLimp_Init does, so a captured
 * mglv3d_debug.log (or Sashimi/console output) can always be checked
 * against the exact source state that produced it. Must NOT be gated by
 * any logging-disable flag. Also baked into the output binary's own
 * filename (link_p5_main_gcc.sh) so the two always agree. */
#define QUAKE3_BUILD_VERSION 278

void GLimp_Init(void)
{
	char buf[1024];
	char buildbuf[64];

	sprintf(buildbuf, "===== quake3-68k-gcc BUILD VERSION %d =====\n", QUAKE3_BUILD_VERSION);
	mglv3d_log(buildbuf);
	ri.Printf(PRINT_ALL, "%s", buildbuf);

	ri.Printf(PRINT_ALL, "Initializing OpenGL subsystem\n");

	GLW_StartOpenGL();

	// get our config strings
	Q_strncpyz( glConfig.vendor_string, (char *)qglGetString (GL_VENDOR), sizeof( glConfig.vendor_string ) );
	Q_strncpyz( glConfig.renderer_string, (char *)qglGetString (GL_RENDERER), sizeof( glConfig.renderer_string ) );
	Q_strncpyz( glConfig.version_string, (char *)qglGetString (GL_VERSION), sizeof( glConfig.version_string ) );
	Q_strncpyz( glConfig.extensions_string, (char *)qglGetString (GL_EXTENSIONS), sizeof( glConfig.extensions_string ) );

	//
	// chipset specific configuration
	//

	Q_strncpyz( buf, glConfig.renderer_string, sizeof(buf) );
	Q_strlwr( buf );

	glConfig.driverType = GLDRV_ICD;
	glConfig.hardwareType = GLHW_GENERIC;

	if ( strstr( buf, "voodoo avenger" ) )
	{
		glConfig.hardwareType = GLHW_3DFX_2D3D;
	}
	
	if ( strstr( buf, "permedia2" ) )
	{
		glConfig.hardwareType = GLHW_PERMEDIA2;
	}
	
	GLW_InitExtensions();
	GLW_InitGamma();

	// mglGetWindowHandle() returns NULL in fullscreen mode (confirmed
	// twice already in this project: Quake2's MGLMainLoop crash, glquake's
	// keyboard-not-working bug) -- this call site dereferenced it
	// unchecked (win->Flags below). mglGetInputWindowHandle() is the
	// already-existing fix for this.
	win = mglGetInputWindowHandle();

	ModifyIDCMP(win, IDCMP_RAWKEY|IDCMP_MOUSEBUTTONS|IDCMP_MOUSEMOVE|IDCMP_DELTAMOVE);
	win->Flags |= WFLG_REPORTMOUSE;

	Sys_EventPort = win->UserPort;

	// Clear issued here, after window/IDCMP setup is fully done, matching
	// glquake's own proven-safe ordering (not at the end of
	// GLW_StartDriverAndSetMode, before the window/IDCMP exists).
	qglClearColor(0,0,0,1);
	qglClear(GL_COLOR_BUFFER_BIT);

	IN_Init(); // was in amiga_main/sys_init ---

	ri.Printf(PRINT_ALL, "... Sys_EventPort at %p\n", Sys_EventPort);
}

void GLimp_Shutdown(void)
{
	IN_Shutdown();

	GLW_RestoreGamma();

	GLW_Shutdown();
}

#if 0 // Cowcat
void GLimp_LogComment( char *comment ) 
{
	if ( glw_state.log_fp )
	{
		fprintf( glw_state.log_fp, "%s", comment );
	}
}
#endif


void GLimp_EndFrame(void)
{
	extern int g_mglv3d_last_render_wait_result;

	if (r_finish->modified)
	{
		mglEnableSync(r_finish->integer);
		r_finish->modified = qfalse;
	}

	//mglUnlockDisplay(); // why if we are using SMART lock ? - Cowcat
	mglSwitchDisplay();

	/* A real V3D render-pipeline stall (control thread genuinely wedged)
	 * never recovers on its own -- every subsequent frame's deferred wait
	 * (MGLFlushPendingRender, context.c) would just fail the same way
	 * forever, looking like a soft lockup to the user instead of a clean
	 * exit. Matches Quake2's own GLimp_EndFrame (gla_imp.c) check of this
	 * same sticky flag.
	 *
	 * HW-CONFIRMED (2026-08-18): calling ri.Error(ERR_FATAL, ...) here
	 * crashes with a real Amiga Guru (81000005), reproducible from a
	 * clean cold boot -- ri.Error routes through Com_Error(ERR_FATAL,...)
	 * (common.c), which runs VM_Forced_Unload_Start/CL_Shutdown/
	 * SV_Shutdown/Com_Shutdown before finally calling Sys_Error -- a large
	 * amount of engine teardown code this port has NEVER exercised before
	 * (nothing had ever reached a fatal error this way until this check
	 * existed), likely still assuming subsystems are further along than
	 * they are this early (right at the start UI, cgame/game VMs not yet
	 * loaded). Quake2's own equivalent (ri.Sys_Error) does NOT have this
	 * problem -- Quake2's architecture routes it directly to the
	 * platform's own minimal Sys_Error, with no engine-wide teardown at
	 * all. Call Sys_Error() directly here too, bypassing Com_Error's
	 * whole chain entirely -- matches Quake2's actual (safe) behavior,
	 * and doing LESS on the way out is the right instinct anyway when
	 * bailing out because the GPU itself may be wedged.
	 *
	 * HW-CONFIRMED round 2 (2026-08-18): no guru this time, but the real
	 * Amiga screen stayed locked/open after exit -- user: "you didn't
	 * unlock the screen on exit." Root cause: Sys_Error -> Sys_Exit
	 * (amiga_main.c) only does NET_Shutdown/LeaveAmigaLibs/exit() -- it
	 * never calls GLimp_Shutdown(), so mglDeleteContext()/MGLTerm() (the
	 * calls that actually close the screen MiniGLV3D opened) never run.
	 * The disk log confirms MGLFlushPendingRender's own STALL DIAG dump
	 * completes in full, including its unconditional bitmapLock release
	 * (context.c) -- that per-frame DMA-safety lock is NOT what's stuck;
	 * it's the screen/window itself, only ever closed via the normal
	 * GLimp_Shutdown() path, which this bail-out never reached. Call it
	 * explicitly here first -- it's the SAME proven teardown the normal
	 * exit path already uses (IN_Shutdown/GLW_RestoreGamma/GLW_Shutdown
	 * -> mglDeleteContext/MGLTerm), not new/untested code like Com_Error's
	 * chain was.
	 *
	 * HW-CONFIRMED round 3 (2026-08-18): GLimp_Shutdown() ALSO crashed with
	 * the SAME Guru 81000005 -- twice now, from two different "run the
	 * proper teardown" attempts (Com_Error's chain, and now
	 * mglDeleteContext/MGLTerm). User correctly shot down my first theory
	 * (freeing memory a still-in-flight GPU might read/write) -- a
	 * genuinely STALLED control thread isn't concurrently doing anything,
	 * there's no race to corrupt via. The real, better-grounded
	 * explanation, matching this exact guru code's own history in this
	 * project (see project_minigl_v3d_uif_texture_padding_fix.md's "Bug
	 * 3" -- teardown code was thoroughly bisected and exonerated there;
	 * the real cause was a texture-allocation bug corrupting the heap
	 * much earlier, only ever detected later by whichever alloc/free call
	 * happened to walk the damaged free-list): freeing ANYTHING via
	 * MGLDeleteContext's chain (tex_FreeTextures/v3d_context_free/
	 * v3d_free/FreeMtex/its own individual buffer frees) risks tripping
	 * over pre-existing corruption from earlier in the run, regardless of
	 * GPU state. The actual fix doesn't need any of those frees at all:
	 * AmigaOS reclaims this whole process's own memory automatically on
	 * exit() -- the ONLY thing that needs explicit closing is the Screen/
	 * Window itself (a cross-process Intuition resource, not auto-
	 * reclaimed). mglEmergencyCloseScreen() (context.c) does exactly that
	 * and nothing else -- sidesteps the "which specific free is unsafe"
	 * question entirely by never calling any of them.
	 *
	 * HW-CONFIRMED round 4 (2026-08-18): a DIFFERENT bug, found via the
	 * startup bisection (test_exitstage) built for the memory-corruption
	 * question -- stage 4 (right after S_Init/Paula) works cleanly once,
	 * but launching the SAME binary again immediately (no reboot) gurus,
	 * while stages 1-3 (before sound init) can be relaunched any number
	 * of times with no issue. Root cause: SNDDMA_Init (amiga_snd.c)
	 * installs a real interrupt vector (SetIntVector) for the Paula audio
	 * interrupt; SNDDMA_Shutdown (same file) is the only thing that
	 * restores it, and it's normally reached via S_Shutdown() ->
	 * CL_Shutdown() -> Com_Error's full chain -- exactly the chain this
	 * bail-out deliberately skips (it gurus for unrelated GPU-memory
	 * reasons). Skipping it here left the Paula interrupt vector pointing
	 * into THIS process's about-to-be-freed image; the NEXT launch's
	 * audio interrupt (or leftover DMA) then calls into memory that
	 * belongs to a different process now -- a real, separate bug from the
	 * screen/memory one above, not another instance of it. S_Shutdown()
	 * itself (snd_main.c) is minimal and safe to call in isolation (sound
	 * interface shutdown, zero a struct, remove console commands) --
	 * nothing GPU/memory-adjacent like Com_Error's chain. */
	if (g_mglv3d_last_render_wait_result != 0)
	{
		extern void S_Shutdown(void);
		S_Shutdown();
		mglEmergencyCloseScreen();
		Sys_Error("V3D render pipeline stalled (wait result=%d, 1=error 2=timeout) -- exiting cleanly rather than soft-locking\n",
			g_mglv3d_last_render_wait_result);
	}

	/*
	if (!r_fullscreen->integer && !in_nograb->integer)
	{
		static uint32 lastGrab = 0;
		uint32 now;

		// Capture the pointer in window mode, unless user wants nograb!
		now = Sys_Milliseconds();

		if (now - lastGrab > 1000)
		{
			IIntuition->SetWindowAttrs((struct Window *) mglGetWindowHandle(), WA_GrabFocus, 100, TAG_DONE);
			lastGrab = now;
		}
	}
	*/
}

