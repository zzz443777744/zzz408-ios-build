<script>
	export default {
		onLaunch: function() {
			console.log('App Launch')
		},
		onShow: function() {
			console.log('App Show')
			try { uni.$emit('p408-app-show') } catch (e) {}
		},
		methods: {
			// 兼容部分调试基座/运行时直接调用 App 组件的 handleAppHide / handleAppShow
			handleAppHide() {},
			handleAppShow() {}
		},
		onHide: function() {
			// 4G MQTT 通道不在这里断开：蓝牙控车/无感入车/后台保活开关与 4G 通道互相独立，
			// 切后台由系统决定挂起，回到前台由首页 onShow 检查并恢复连接。
			console.log('App Hide')
			// 页面 onHide 在设置页等子页面场景不会替首页做原生交接，这里统一广播应用切后台事件
			try { uni.$emit('p408-app-hide') } catch (e) {}
		}
	}
</script>

<style>
	page {
		background-color: #0E1116;
		-webkit-text-size-adjust: 100%;
		text-size-adjust: 100%;
	}
</style>